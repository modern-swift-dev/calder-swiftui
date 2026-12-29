#if canImport(SwiftUI)
    #if os(iOS) && !targetEnvironment(macCatalyst)
        import AVFoundation
        import CalderUIKit
        import Combine
        import os
        import SwiftUI
        import Vision
        import VisionKit

        /// A protocol that defines the delegate methods for `BarcodeSelectorViewController`.
        @MainActor public protocol BarcodeSelectorViewControllerDelegate: AnyObject {
            /// Called when a barcode is successfully recognized by the scanner.
            ///
            /// Scanning is stopped before the call. Call ``BarcodeSelectorViewController/start()`` to pick another code.
            /// - Parameters:
            ///   - dataScanner: The `BarcodeSelectorViewController` instance that recognized the barcode.
            ///   - result: A tuple containing the recognized barcode string and its symbology.
            func onBarcodeRecognized(_ dataScanner: BarcodeSelectorViewController, result: (String, VNBarcodeSymbology?))
        }

        /// The previous, misspelled name of ``BarcodeSelectorViewControllerDelegate``.
        @available(*, deprecated, renamed: "BarcodeSelectorViewControllerDelegate")
        public typealias BarcodeSelectoViewControllerDelegate = BarcodeSelectorViewControllerDelegate

        /// The previous, misspelled name of ``BarcodeSelectorViewController``.
        @available(*, deprecated, renamed: "BarcodeSelectorViewController")
        public typealias BarcodeSelectoViewController = BarcodeSelectorViewController

        /// A `UIViewController` that integrates `DataScannerViewController` from VisionKit to provide barcode scanning functionality.
        /// It allows for customization of recognized data types and visual highlighting of detected items.
        public class BarcodeSelectorViewController: UIViewController {

            /// The color used to highlight detected barcodes. Defaults to `.systemBlue`.
            public var highlightColor: UIColor = .systemBlue

            /// The delegate that receives barcode recognition events.
            public weak var scanDelegate: any BarcodeSelectorViewControllerDelegate?

            /// Initializes a new `BarcodeSelectorViewController` instance.
            ///
            /// The selector asks for camera access when it first appears. When access is denied or restricted, it shows a
            /// message with a button that opens Settings, and starts scanning when the app becomes active with access granted.
            public init() {
                super.init(nibName: nil, bundle: nil)
                modalPresentationStyle = .fullScreen
                NotificationCenter.default.addObserver(
                    self,
                    selector: #selector(applicationDidBecomeActive),
                    name: UIApplication.didBecomeActiveNotification,
                    object: nil
                )
            }

            /// Initializes a new `BarcodeSelectorViewController` instance from a coder (unavailable).
            required init?(coder: NSCoder) {
                nil
            }

            /// Whether the device supports VisionKit's `DataScannerViewController`.
            ///
            /// The selector shows an unavailable message instead of the scanner when this is `false`, for example in
            /// Simulator or on a Mac. Check it to hide scanning entry points on such devices.
            public static var isSupported: Bool {
                DataScannerViewController.isSupported
            }

            /// Whether the data scanner can be used now: the device supports it, camera access is granted, and no
            /// restrictions apply.
            public static var isAvailable: Bool {
                DataScannerViewController.isAvailable
            }

            /// The theme used by the message shown when the selector cannot scan.
            public var themeDefinition = ThemeDefinition() {
                didSet {
                    unavailableHost?.rootView = unavailableMessage
                }
            }

            /// Whether the device supports the data scanner. Read once, when the selector is created.
            var isScannerSupported = BarcodeSelectorViewController.isSupported

            /// Returns whether the data scanner can be used now, for example because camera access is granted.
            var isScannerAvailable: @MainActor () -> Bool = { BarcodeSelectorViewController.isAvailable }

            /// The camera-permission checks performed before the scanner starts.
            var cameraAccess = BarcodeScannerCameraAccess.live

            /// The pending camera-permission prompt, if any.
            private var accessRequest: Task<Void, Never>?

            /// Whether the scanner should scan while the view is on screen, which ``start()`` and ``stop()`` change.
            private var wantsToScan = true

            /// Whether the view is on screen or about to be.
            private var isOnScreen = false

            /// Why the selector shows a message instead of the scanner, if it does.
            private(set) var unavailableReason: BarcodeScannerUnavailableView.Reason?

            /// The hosting controller that displays the message for ``unavailableReason``.
            private var unavailableHost: UIHostingController<AnyView>?

            /// The themed message for ``unavailableReason``.
            private var unavailableMessage: AnyView {
                AnyView(
                    BarcodeScannerUnavailableView(reason: unavailableReason ?? .unsupported) { [weak self] in
                        self?.openSettings()
                    }
                    .environment(\.themeDefinition, themeDefinition)
                )
            }

            /// A dictionary to keep track of highlight views by their `RecognizedItem` UUID.
            private var highlightViewByUuid: [UUID: UIView] = [:]

            /// The data scanner on screen, or `nil` while the selector shows a message instead.
            private var scanner: DataScannerViewController?

            /// Creates a data scanner for ``recognizedTypes``, which it can't change later.
            private func makeScanner() -> DataScannerViewController {
                let vc = DataScannerViewController(
                    recognizedDataTypes: recognizedTypes,
                    qualityLevel: .balanced,
                    recognizesMultipleItems: true,
                    isHighFrameRateTrackingEnabled: false,
                    isPinchToZoomEnabled: true,
                    isGuidanceEnabled: true,
                    isHighlightingEnabled: false
                )
                vc.delegate = self
                return vc
            }

            /// The set of recognized data types and symbologies the scanner should look for.
            /// Defaults to `.barcode` with only `.qr` symbology.
            ///
            /// A change while the scanner is on screen applies immediately.
            public var recognizedTypes: Set<DataScannerViewController.RecognizedDataType> = [
                .barcode(
                    symbologies: [.qr]
                )
            ] {
                didSet {
                    // The equality of the types ignores their symbologies, which only their descriptions show.
                    guard Set(recognizedTypes.map { String(describing: $0) }) != Set(oldValue.map { String(describing: $0) }) else {
                        return
                    }
                    replaceScanner()
                }
            }

            /// Replaces the data scanner with one that recognizes the current ``recognizedTypes``, and scans if the old one did.
            private func replaceScanner() {
                guard let scanner else {
                    return
                }
                let wasScanning = scanner.isScanning
                removeScanner()
                showScanner()
                if wasScanning {
                    startScanning()
                }
            }

            /// Called after the controller's view is loaded into memory.
            /// Shows the scanner, the unsupported message when the device cannot run it, or the permission-denied message
            /// with an Open Settings button when it isn't available, for example because camera access is denied.
            override public func viewDidLoad() {
                super.viewDidLoad()
                updateContent()
            }

            /// Called just before the view appears. Checks again whether the scanner is available, asks for camera access when
            /// it is undetermined, and starts scanning unless ``stop()`` was called.
            /// - Parameter animated: If `true`, the view is being added to the window using an animation.
            override public func viewWillAppear(_ animated: Bool) {
                super.viewWillAppear(animated)
                isOnScreen = true
                updateContent()
                requestCameraAccessIfNeeded()
                startScanning()
            }

            /// Called just before the view disappears. Pauses the scanning process until the view appears again.
            /// - Parameter animated: If `true`, the view is being removed from the window using an animation.
            override public func viewWillDisappear(_ animated: Bool) {
                super.viewWillDisappear(animated)
                isOnScreen = false
                scanner?.stopScanning()
            }

            /// Stops the barcode scanning session until ``start()`` is called, also when the view disappears and comes back.
            public func stop() {
                wantsToScan = false
                scanner?.stopScanning()
            }

            /// Starts the barcode scanning session.
            ///
            /// Off screen, or while the selector shows a message because the scanner isn't available, scanning starts once the
            /// view appears or the scanner becomes available.
            public func start() {
                wantsToScan = true
                startScanning()
            }

            /// Starts the data scanner when the selector is on screen, shows it, and should scan. Shows a message if it can't start.
            private func startScanning() {
                guard isOnScreen, wantsToScan, let scanner else {
                    return
                }
                do {
                    try scanner.startScanning()
                } catch {
                    os_log("%{private}@", log: .default, type: .error, String(describing: error))
                    if let error = error as? DataScannerViewController.ScanningUnavailable {
                        showMessage(for: error)
                    }
                }
            }

            /// Opens the app's page in the Settings app.
            private func openSettings() {
                guard let url = URL(string: UIApplication.openSettingsURLString) else {
                    return
                }
                view.window?.windowScene?.open(url, options: nil)
            }
        }

        // MARK: - Availability
        extension BarcodeSelectorViewController {
            /// Shows the scanner when it is available, and otherwise a message that says why not. Shows neither before the
            /// user has answered the camera-permission prompt.
            private func updateContent() {
                guard isScannerSupported else {
                    showMessage(.unsupported)
                    return
                }
                guard cameraAccess.authorizationStatus() != .notDetermined else {
                    return
                }
                if isScannerAvailable() {
                    showScanner()
                } else {
                    showMessage(.permissionDenied)
                }
            }

            /// Prompts for camera access once when it is undetermined, then shows the scanner or the permission-denied message.
            private func requestCameraAccessIfNeeded() {
                guard isScannerSupported, accessRequest == nil, cameraAccess.authorizationStatus() == .notDetermined else {
                    return
                }
                let requestAccess = cameraAccess.requestAccess
                accessRequest = Task { [weak self] in
                    _ = await requestAccess()
                    guard let self else {
                        return
                    }
                    accessRequest = nil
                    showScannerIfAvailable()
                }
            }

            /// Checks the availability again when the app becomes active, so access granted in Settings starts the scanner.
            @objc private func applicationDidBecomeActive() {
                guard isOnScreen else {
                    return
                }
                showScannerIfAvailable()
            }

            /// Updates the content, and starts the scanner if it replaced a message.
            private func showScannerIfAvailable() {
                let hadScanner = scanner != nil
                updateContent()
                if !hadScanner {
                    startScanning()
                }
            }

            /// Shows the data scanner instead of a message.
            private func showScanner() {
                guard scanner == nil else {
                    return
                }
                unavailableReason = nil
                unavailableHost?.removeViewAndControllerFromParentViewController()
                unavailableHost = nil
                let scanner = makeScanner()
                self.scanner = scanner
                embed(scanner)
            }

            /// Stops the data scanner and removes it with its highlights.
            private func removeScanner() {
                scanner?.stopScanning()
                scanner?.removeViewAndControllerFromParentViewController()
                scanner = nil
                highlightViewByUuid.removeAll()
            }

            /// Shows the message for `reason` instead of the data scanner.
            /// - Parameter reason: Why the selector cannot scan.
            private func showMessage(_ reason: BarcodeScannerUnavailableView.Reason) {
                removeScanner()
                unavailableReason = reason
                if let unavailableHost {
                    unavailableHost.rootView = unavailableMessage
                } else {
                    let host = UIHostingController(rootView: unavailableMessage)
                    unavailableHost = host
                    embed(host)
                }
            }

            /// Adds `child` and pins its view to the edges of this controller's view.
            /// - Parameter child: The scanner, or the message shown instead of it.
            private func embed(_ child: UIViewController) {
                addChildViewController(child, toContainerView: view)
                child.view.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate {
                    child.view.pinned(to: view)
                }
            }

            /// Shows the message that matches an error of the data scanner.
            /// - Parameter error: Why the data scanner can't scan.
            private func showMessage(for error: DataScannerViewController.ScanningUnavailable) {
                switch error {
                    case .unsupported:
                        showMessage(.unsupported)
                    case .cameraRestricted:
                        showMessage(.permissionDenied)
                    @unknown default:
                        showMessage(.permissionDenied)
                }
            }
        }

        // MARK: - DataScannerViewControllerDelegate
        extension BarcodeSelectorViewController: DataScannerViewControllerDelegate {
            /// Called when the data scanner can no longer scan, for example because camera access was restricted.
            /// Shows the matching message instead of the scanner.
            /// - Parameters:
            ///   - dataScanner: The data scanner view controller.
            ///   - error: Why the data scanner can't scan.
            public func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
                showMessage(for: error)
            }

            /// Called when the user taps on a recognized item in the scanner's overlay.
            /// If the tapped item is a barcode, scanning stops and its value is passed to the delegate, which can call
            /// ``start()`` to keep scanning.
            /// - Parameters:
            ///   - dataScanner: The data scanner view controller.
            ///   - item: The recognized item that was tapped.
            public func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
                switch item {
                    case let .barcode(value):
                        if let barcode = value.payloadStringValue {
                            dataScanner.stopScanning()
                            scanDelegate?.onBarcodeRecognized(self, result: (barcode, value.observation.symbology))
                        }
                    default:
                        break
                }
            }

            /// Called when new items are added to the list of recognized items.
            /// Creates or updates highlight views for the newly added items.
            /// - Parameters:
            ///   - dataScanner: The data scanner view controller.
            ///   - addedItems: An array of recognized items that were newly added.
            ///   - allItems: An array of all currently recognized items.
            public func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
                for item in addedItems {
                    createOrUpdateHighlightView(for: item)
                }
            }

            /// Called when existing recognized items are updated (e.g., their bounds change).
            /// Updates the highlight views for the modified items.
            /// - Parameters:
            ///   - dataScanner: The data scanner view controller.
            ///   - updatedItems: An array of recognized items that were updated.
            ///   - allItems: An array of all currently recognized items.
            public func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
                for item in updatedItems {
                    createOrUpdateHighlightView(for: item)
                }
            }

            /// Called when recognized items are removed from the list.
            /// Removes the corresponding highlight views.
            /// - Parameters:
            ///   - dataScanner: The data scanner view controller.
            ///   - removedItems: An array of recognized items that were removed.
            ///   - allItems: An array of all currently recognized items.
            public func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {
                for item in removedItems {
                    if let view = highlightViewByUuid.removeValue(forKey: item.id) {
                        view.removeFromSuperview()
                    }
                }
            }

            /// Creates a new highlight view for a recognized item or updates an existing one.
            /// - Parameter item: The `RecognizedItem` for which to create or update the highlight.
            private func createOrUpdateHighlightView(for item: RecognizedItem) {
                if let view = highlightViewByUuid[item.id] {
                    view.frame = item.bounds.cgRect(padding: .spacingSmall)
                    highlightViewByUuid[item.id] = view
                } else {
                    let highlightView = UIView()
                    highlightView.layer.borderColor = highlightColor.cgColor
                    highlightView.layer.borderWidth = 2.0
                    highlightView.backgroundColor = highlightColor.withAlphaComponent(0.15)
                    highlightView.frame = item.bounds.cgRect(padding: .spacingSmall)
                    scanner?.overlayContainerView.addSubview(highlightView)
                    highlightViewByUuid[item.id] = highlightView
                }
            }
        }

        // MARK: - RecognizedItem.Bounds Extension
        extension RecognizedItem.Bounds {
            /// Calculates a `CGRect` from the recognized item's bounds with optional padding.
            /// - Parameter padding: The amount of padding to apply around the bounds. Defaults to `0`.
            /// - Returns: A `CGRect` representing the item's bounds with the specified padding.
            func cgRect(padding: CGFloat = 0) -> CGRect {
                // Calculate the origin (top-left corner)
                var origin = topLeft
                origin.x -= (padding / 2.0)
                origin.y -= (padding / 2.0)

                // Calculate the width and height
                let width = topRight.x - topLeft.x + padding
                let height = bottomLeft.y - topLeft.y + padding

                // Create and return the CGRect
                return CGRect(x: origin.x, y: origin.y, width: width, height: height)
            }
        }
    #endif

#endif
