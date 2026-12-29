#if canImport(SwiftUI)
    #if os(iOS) && !targetEnvironment(macCatalyst)
        import CalderUIKit
        import Combine
        import os
        import SwiftUI
        import Vision
        import VisionKit

        /// A protocol that defines the delegate methods for `BarcodeSelectorViewController`.
        @MainActor public protocol BarcodeSelectorViewControllerDelegate: AnyObject {
            /// Called when a barcode is successfully recognized by the scanner.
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
            public init() {
                super.init(nibName: nil, bundle: nil)
                modalPresentationStyle = .fullScreen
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

            /// Whether the data scanner can be used now, for example because camera access is granted. Read once, when the
            /// selector is created.
            var isScannerAvailable = BarcodeSelectorViewController.isAvailable

            /// Whether the selector shows the scanner instead of a message.
            private var canScan: Bool {
                isScannerSupported && isScannerAvailable
            }

            /// Why the selector shows a message instead of the scanner, if it does.
            private(set) var unavailableReason: BarcodeScannerUnavailableView.Reason?

            /// The hosting controller that displays the unsupported message.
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

            /// The underlying `DataScannerViewController` instance used for scanning.
            private lazy var scanner = makeScanner()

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
                guard isViewLoaded, canScan else {
                    return
                }
                let wasScanning = scanner.isScanning
                scanner.stopScanning()
                scanner.removeViewAndControllerFromParentViewController()
                highlightViewByUuid.removeAll()
                scanner = makeScanner()
                embed(scanner)
                if wasScanning {
                    start()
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

            /// Called after the controller's view is loaded into memory.
            /// Configures the layout of the scanner view within the controller's view. Shows an unsupported message when
            /// the device cannot run the data scanner, or the permission-denied message with an Open Settings button when
            /// the scanner isn't available, for example because camera access is denied.
            override public func viewDidLoad() {
                super.viewDidLoad()
                let child: UIViewController
                if canScan {
                    child = scanner
                } else {
                    unavailableReason = isScannerSupported ? .permissionDenied : .unsupported
                    let host = UIHostingController(rootView: unavailableMessage)
                    unavailableHost = host
                    child = host
                }
                embed(child)
            }

            /// Called just before the view appears. Starts the scanning process.
            /// - Parameter animated: If `true`, the view is being added to the window using an animation.
            override public func viewWillAppear(_ animated: Bool) {
                super.viewWillAppear(animated)
                start()
            }

            /// Called just before the view disappears. Stops the scanning process.
            /// - Parameter animated: If `true`, the view is being removed from the window using an animation.
            override public func viewWillDisappear(_ animated: Bool) {
                super.viewWillDisappear(animated)
                stop()
            }

            /// Stops the barcode scanning session. Does nothing when the scanner isn't supported or available.
            public func stop() {
                guard canScan else {
                    return
                }
                scanner.stopScanning()
            }

            /// Starts the barcode scanning session. Does nothing when the scanner isn't supported or available.
            public func start() {
                guard canScan else {
                    return
                }
                do {
                    try scanner.startScanning()
                } catch {
                    os_log("%{private}@", log: .default, type: .error, String(describing: error))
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

        // MARK: - DataScannerViewControllerDelegate
        extension BarcodeSelectorViewController: DataScannerViewControllerDelegate {
            /// Called when the user taps on a recognized item in the scanner's overlay.
            /// If the tapped item is a barcode, its value is passed to the delegate.
            /// - Parameters:
            ///   - dataScanner: The data scanner view controller.
            ///   - item: The recognized item that was tapped.
            public func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
                switch item {
                    case let .barcode(value):
                        if let barcode = value.payloadStringValue {
                            scanDelegate?.onBarcodeRecognized(self, result: (barcode, value.observation.symbology))
                            dataScanner.stopScanning()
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
                    scanner.overlayContainerView.addSubview(highlightView)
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
