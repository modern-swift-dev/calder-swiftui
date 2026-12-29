#if canImport(Darwin)
    #if !os(macOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
        import Foundation
        import PhotosUI
        import UIKit

        /// Presents `PHPickerViewController` for the photo library and `UIImagePickerController` for the camera.
        @MainActor
        struct SystemImagePickerPresenter: ImagePickerPresenting {

            func isAvailable(_ source: ImagePickerSource) -> Bool {
                switch source {
                    case .photoLibrary:
                        true
                    case .camera:
                        UIImagePickerController.isSourceTypeAvailable(.camera)
                }
            }

            func presentPicker(source: ImagePickerSource, limit: Int, from viewController: UIViewController) async throws -> [UIImage] {
                guard viewController.viewIfLoaded?.window != nil else {
                    throw ImagePickerError.cannotPresent
                }
                let session = Session()
                await session.run(from: viewController) {
                    switch source {
                        case .photoLibrary:
                            var configuration = PHPickerConfiguration()
                            configuration.filter = .images
                            configuration.selectionLimit = limit
                            configuration.selection = limit == 1 ? .default : .ordered
                            let picker = PHPickerViewController(configuration: configuration)
                            picker.delegate = session
                            return picker
                        case .camera:
                            let picker = UIImagePickerController()
                            picker.sourceType = .camera
                            picker.delegate = session
                            return picker
                    }
                }
                switch session.selection {
                    case nil:
                        return []
                    case let .photo(image):
                        return [image]
                    case let .providers(providers):
                        return try await ImagePickerResults.images(from: providers, limit: limit, load: Self.loadImage)
                }
            }

            private static func loadImage(from provider: NSItemProvider) async throws -> UIImage? {
                guard provider.canLoadObject(ofClass: UIImage.self) else {
                    return nil
                }
                return try await withCheckedThrowingContinuation { continuation in
                    provider.loadObject(ofClass: UIImage.self) { object, error in
                        if let error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume(returning: object as? UIImage)
                        }
                    }
                }
            }

            /// Owns one presentation and acts as the picker's delegate. The delegate properties are weak, so the
            /// caller keeps the session alive while it awaits `run(from:makePicker:)`.
            @MainActor
            private final class Session: NSObject, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate,
                UINavigationControllerDelegate, UIAdaptivePresentationControllerDelegate {

                enum Selection {
                    case photo(UIImage)
                    case providers([NSItemProvider])
                }

                /// What the user picked, or `nil` when they cancelled. Kept here, rather than passed through the
                /// continuation, because `NSItemProvider` isn't `Sendable`.
                private(set) var selection: Selection?

                private var continuation: CheckedContinuation<Void, Never>?

                /// Presents a picker and waits for it to go away.
                /// - Parameters:
                ///   - presenter: The view controller to present the picker from.
                ///   - makePicker: Creates the picker. Only UIKit keeps the picker, so its release ends the wait.
                func run(from presenter: UIViewController, makePicker: () -> UIViewController) async {
                    await withCheckedContinuation { continuation in
                        self.continuation = continuation
                        let picker = makePicker()
                        picker.presentationController?.delegate = self
                        picker.view.addSubview(PickerExitView(picker: picker, session: self))
                        presenter.present(picker, animated: true)
                    }
                }

                /// Ends the wait. Does nothing when it has already ended.
                func end() {
                    continuation?.resume()
                    continuation = nil
                }

                private func finish(_ selection: Selection?, dismissing picker: UIViewController) {
                    self.selection = self.selection ?? selection
                    picker.dismiss(animated: true) {
                        self.end()
                    }
                }

                func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
                    finish(results.isEmpty ? nil : .providers(results.map(\.itemProvider)), dismissing: picker)
                }

                func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
                    if let image = info[.originalImage] as? UIImage {
                        finish(.photo(image), dismissing: picker)
                    } else {
                        finish(nil, dismissing: picker)
                    }
                }

                func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
                    finish(nil, dismissing: picker)
                }

                func presentationControllerDidDismiss(_: UIPresentationController) {
                    end()
                }
            }

            /// Invisible view inside a picker that ends the session when the picker goes away without telling its
            /// delegate, which is what happens when the app dismisses it.
            private final class PickerExitView: UIView {
                private weak var picker: UIViewController?
                private let session: Session
                private var wasInWindow = false

                init(picker: UIViewController, session: Session) {
                    self.picker = picker
                    self.session = session
                    super.init(frame: .zero)
                    isHidden = true
                }

                @available(*, unavailable)
                required init?(coder _: NSCoder) {
                    fatalError("init(coder:) has not been implemented")
                }

                override func didMoveToWindow() {
                    super.didMoveToWindow()
                    if window != nil {
                        wasInWindow = true
                    } else if wasInWindow {
                        // Checked in the next main-actor turn, because a transition can move the view between
                        // containers. A screen presented over the picker also takes it out of the window.
                        Task { [weak self] in
                            if let self, window == nil, picker?.presentedViewController == nil {
                                session.end()
                            }
                        }
                    }
                }

                /// Covers a picker that was dismissed under another screen, or before UIKit had shown it.
                deinit {
                    Task { @MainActor [session] in
                        session.end()
                    }
                }
            }
        }
    #endif

#endif
