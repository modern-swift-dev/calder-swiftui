#if canImport(Darwin)
    #if !os(macOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
        import CalderUIKit
        import Foundation
        import PhotosUI
        import Testing
        import UIKit

        /// Calls `pickImages` with the system's photo picker from a hosted view controller.
        @Suite(.serialized, .timeLimit(.minutes(1)))
        @MainActor struct ImagePickerPresentationTests {

            /// Records how a call to `pickImages` ended, so a test can check a call that never returns.
            @MainActor private final class Call {
                private(set) var result: Result<[UIImage], any Error>?

                init(from viewController: UIViewController, limit: Int = 1) {
                    Task {
                        do {
                            result = try await .success(viewController.pickImages(source: .photoLibrary, limit: limit))
                        } catch {
                            result = .failure(error)
                        }
                    }
                }

                /// The number of images returned, or `nil` when the call threw or hasn't returned.
                var imageCount: Int? {
                    try? result?.get().count
                }

                var error: ImagePickerError? {
                    guard case let .failure(error) = result else {
                        return nil
                    }
                    return error as? ImagePickerError
                }
            }

            /// Shows what it presents as a subview. UIKit's own transitions need a connected scene, which the
            /// test host doesn't have.
            private final class PresentingViewController: UIViewController {
                enum Presentation {
                    case shown
                    /// What UIKit does when the picker is dismissed before its content is ready.
                    case dropped
                }

                var presentation = Presentation.shown
                private(set) var picker: UIViewController?

                override func present(_ viewControllerToPresent: UIViewController, animated _: Bool, completion _: (() -> Void)?) {
                    if presentation == .shown {
                        picker = viewControllerToPresent
                        view.addSubview(viewControllerToPresent.view)
                    }
                }

                override func dismiss(animated _: Bool, completion _: (() -> Void)?) {
                    picker?.view.removeFromSuperview()
                }
            }

            private let window: UIWindow
            private let root = PresentingViewController()

            init() {
                window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
                window.rootViewController = root
                window.isHidden = false
            }

            @Test func `dismissing the picker from code ends the call without images`() async throws {
                defer { window.isHidden = true }
                let call = Call(from: root)
                try await waitUntil { root.picker != nil }
                #expect(call.result == nil)

                root.dismiss(animated: false, completion: nil)

                try await waitUntil { call.imageCount == 0 }
            }

            @Test func `replacing the root view controller ends the call without images`() async throws {
                defer { window.isHidden = true }
                let call = Call(from: root)
                try await waitUntil { root.picker != nil }

                window.rootViewController = UIViewController()

                try await waitUntil { call.imageCount == 0 }
            }

            @Test func `a picker taken out of its window for a moment keeps the call waiting`() async throws {
                defer { window.isHidden = true }
                let call = Call(from: root)
                try await waitUntil { root.picker != nil }
                let pickerView = try #require(root.picker?.view)

                pickerView.removeFromSuperview()
                root.view.addSubview(pickerView)
                // The next call goes through the same steps, so its end proves the first one had time to end.
                let other = PresentingViewController()
                root.view.addSubview(other.view)
                let otherCall = Call(from: other)
                try await waitUntil { other.picker != nil }
                other.dismiss(animated: false, completion: nil)
                try await waitUntil { otherCall.imageCount == 0 }

                #expect(call.result == nil)
                root.dismiss(animated: false, completion: nil)
                try await waitUntil { call.imageCount == 0 }
            }

            @Test func `a view controller outside a window throws`() async throws {
                window.isHidden = true
                let call = Call(from: UIViewController())

                try await waitUntil { call.error == .cannotPresent }
            }

            @Test func `dismissing the picker before it appears ends the call without images`() async throws {
                defer { window.isHidden = true }
                root.presentation = .dropped
                let call = Call(from: root)

                try await waitUntil { call.imageCount == 0 }
            }

            @Test(arguments: [0, 2]) func `picking several images uses ordered selection`(limit: Int) async throws {
                defer { window.isHidden = true }
                let call = Call(from: root, limit: limit)
                try await waitUntil { root.picker != nil }

                let configuration = try #require(root.picker as? PHPickerViewController).configuration

                #expect(configuration.selection == .ordered)
                #expect(configuration.selectionLimit == limit)
                root.dismiss(animated: false, completion: nil)
                try await waitUntil { call.imageCount == 0 }
            }

            private func waitUntil(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
                let deadline = ContinuousClock.now.advanced(by: .seconds(5))
                while !condition(), ContinuousClock.now < deadline {
                    try await Task.sleep(for: .milliseconds(10))
                }
                try #require(condition(), sourceLocation: sourceLocation)
            }
        }
    #endif
#endif
