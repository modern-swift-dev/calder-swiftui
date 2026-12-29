#if canImport(SwiftUI)
    #if os(iOS)
        import AVFoundation
        import CalderUIKit
        import Foundation
        import SwiftUI
        import Synchronization

        /// A view controller that fills its view with a ``BarcodeScannerView`` and reports scanned codes through
        /// ``callback``. It handles camera permission and shows a message when the camera can't be used.
        ///
        /// The app must declare `NSCameraUsageDescription` in its `Info.plist`. In SwiftUI, use `BarcodeScanner`.
        /// Available on iOS.
        public class BarcodeScannerViewController: UIViewController {

            /// The metadata object types to detect, or `nil` for every available barcode type.
            public internal(set) var supportedTypes: [AVMetadataObject.ObjectType]? {
                get {
                    requestedTypes.withLock { $0 }
                }
                set {
                    guard newValue != supportedTypes else {
                        return
                    }
                    requestedTypes.withLock { $0 = newValue }
                    barcodeScanner.updateSupportedObjectTypes()
                }
            }

            /// The storage of ``supportedTypes``, which the scanner view also reads on its session queue.
            private nonisolated let requestedTypes: Mutex<[AVMetadataObject.ObjectType]?>

            /// The configuration of the scanner view this controller creates.
            private let scannerModel: BarcodeScannerView.Model
            /// Called on the main actor with a scanned code's string value and type. Does nothing by default.
            ///
            /// Detection is suspended before the call, and stays suspended when the view disappears and comes back; call
            /// ``start()`` to scan the next code. When the scanner model has
            /// a `repeatCooldown`, detection keeps running and this is called for every code.
            public var callback: (String, AVMetadataObject.ObjectType) -> Void = { _, _ in }

            /// The theme used by the message shown when the scanner cannot use the camera.
            public var themeDefinition = ThemeDefinition() {
                didSet {
                    updateUnavailableMessage()
                }
            }

            /// The camera-permission checks performed before the camera starts.
            var cameraAccess = BarcodeScannerCameraAccess.live

            /// Why the scanner currently shows a message instead of the camera feed, if it does.
            private(set) var unavailableReason: BarcodeScannerUnavailableView.Reason?

            /// The hosting controller that displays the message for ``unavailableReason``.
            private var unavailableHost: UIHostingController<AnyView>?

            /// The pending camera-permission prompt, if any.
            private var accessRequest: Task<Void, Never>?

            /// Creates a scanner view controller.
            ///
            /// The scanner asks for camera access when it first appears. When access is denied or restricted, it shows a
            /// message with a button that opens Settings, and starts scanning when the app becomes active with access granted.
            /// - Parameter supportedTypes: The metadata object types to detect, or `nil` for every available barcode type.
            public convenience init(supportedTypes: [AVMetadataObject.ObjectType]? = nil) {
                self.init(supportedTypes: supportedTypes, scannerModel: Self.defaultScannerModel)
            }

            /// Creates a scanner view controller whose scanner view uses `scannerModel`.
            ///
            /// The scanner asks for camera access when it first appears, as in ``init(supportedTypes:)``.
            /// - Parameters:
            ///   - supportedTypes: The metadata object types to detect, or `nil` for every available barcode type.
            ///   - scannerModel: The configuration of the scanner view, such as whether the torch is on.
            public init(supportedTypes: [AVMetadataObject.ObjectType]? = nil, scannerModel: BarcodeScannerView.Model) {
                requestedTypes = Mutex(supportedTypes)
                self.scannerModel = scannerModel
                super.init(nibName: nil, bundle: nil)
                NotificationCenter.default.addObserver(
                    self,
                    selector: #selector(applicationDidBecomeActive),
                    name: UIApplication.didBecomeActiveNotification,
                    object: nil
                )
            }

            /// The configuration ``init(supportedTypes:)`` gives its scanner view: a black background and a scan region
            /// 40% as wide as the view.
            public static var defaultScannerModel: BarcodeScannerView.Model {
                BarcodeScannerView.Model(backgroundColor: UIColor.black, scanRegionWidthRatio: 0.4)
            }

            /// Returns `nil`: this controller can't be created from a storyboard or nib.
            ///
            /// - Parameter coder: Ignored.
            public required init?(coder: NSCoder) {
                nil
            }

            /// The barcode scanner view responsible for capturing QR codes.
            lazy var barcodeScanner: BarcodeScannerView = {
                let view = BarcodeScannerView(model: scannerModel)
                view.translatesAutoresizingMaskIntoConstraints = false
                view.delegate = self
                view.onInterruptionChange = { [weak self] in
                    self?.interruptionDidChange()
                }
                return view
            }()

            /// Called after the controller's view is loaded into memory.
            /// Configures the layout of subviews and sets up gesture recognizers and navigation items.
            override public func viewDidLoad() {
                super.viewDidLoad()
                view.addSubview(barcodeScanner)
                NSLayoutConstraint.activate {
                    barcodeScanner.pinned(to: view)
                }
            }

            /// The scanner state most recently applied with ``apply(_:)``.
            private(set) var state: BarcodeScanner.State = .pristine

            /// Whether a delivered code is waiting for ``resultDidReset()`` or ``start()`` before detection resumes.
            private var isAwaitingResultReset = false

            /// Whether the view is on screen or about to be. Off screen, state changes are only recorded.
            private var isOnScreen = false

            /// Called just before the view appears.
            /// Resets the scanner and starts/resumes the scanning process, unless the applied state is
            /// `.suspended` (the camera starts but detection stays paused) or `.finished` (nothing starts). After a
            /// delivered code, only the camera starts: detection stays paused until ``start()``.
            override public func viewWillAppear(_ animated: Bool) {
                super.viewWillAppear(animated)
                isOnScreen = true
                switch state {
                    case .pristine,
                         .scanning:
                        if isAwaitingResultReset {
                            startCameraIfPermitted()
                        } else {
                            start()
                        }
                    case .suspended:
                        barcodeScanner.suspend()
                        startCameraIfPermitted()
                    case .finished:
                        barcodeScanner.suspend()
                        stop()
                }
            }

            /// Called just before the view disappears.
            /// Suspends the scanning process.
            override public func viewWillDisappear(_ animated: Bool) {
                super.viewWillDisappear(animated)
                isOnScreen = false
                barcodeScanner.suspend()
            }

            /// Starts scanning for a new code, also after a delivered one.
            ///
            /// The camera starts once camera access is granted; the user is prompted when access is undetermined.
            public func start() {
                isAwaitingResultReset = false
                barcodeScanner.resetLastScan()
                startCameraIfPermitted()
                barcodeScanner.resume()
            }

            /// Whether the torch is on, or will be on once the camera starts.
            ///
            /// Setting it turns the torch on or off while the camera runs. A device without a torch ignores it.
            public var isTorchOn: Bool {
                get { barcodeScanner.isTorchOn }
                set { barcodeScanner.setTorch(newValue) }
            }

            /// The camera's zoom factor, clamped to the range the camera supports.
            ///
            /// Setting it zooms the camera while it runs, and before it starts, the factor applies once it does. `1` is no zoom.
            /// The scanner view also zooms when the user pinches it; ``onZoomFactorChange`` reports those changes.
            public var zoomFactor: CGFloat {
                get { barcodeScanner.zoomFactor }
                set { barcodeScanner.setZoomFactor(newValue) }
            }

            /// Called with the new zoom factor, clamped to the camera's range, each time the user's pinch changes it.
            public var onZoomFactorChange: ((CGFloat) -> Void)? {
                get { barcodeScanner.onZoomFactorChange }
                set { barcodeScanner.onZoomFactorChange = newValue }
            }

            /// Whether this device's back camera has a torch.
            ///
            /// Check it to hide a torch button on devices without one, such as iPad and Simulator.
            public static var isTorchAvailable: Bool {
                AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)?.hasTorch ?? false
            }

            /// Stop scanning
            public func stop() {
                barcodeScanner.stop()
            }

            /// Applies a scanner state when it differs from the current one.
            ///
            /// `.scanning` starts the camera if needed and resumes detection, `.suspended` pauses detection while
            /// the camera keeps running, and `.finished` pauses detection and stops the camera. `.pristine` changes nothing.
            /// Off screen, the state is only recorded, and applies when the view appears.
            /// - Parameter newState: The state to apply.
            func apply(_ newState: BarcodeScanner.State) {
                guard newState != state else {
                    return
                }
                state = newState
                if newState == .scanning {
                    isAwaitingResultReset = false
                }
                guard isOnScreen else {
                    return
                }

                switch newState {
                    case .pristine:
                        break
                    case .scanning:
                        start()
                    case .suspended:
                        barcodeScanner.suspend()
                    case .finished:
                        barcodeScanner.suspend()
                        stop()
                }
            }
        }

        // MARK: Camera Access

        extension BarcodeScannerViewController {
            /// Whether the device has a back camera the scanner can use.
            ///
            /// The scanner shows an unavailable message when this is `false`, for example in Simulator or on a Mac without a
            /// back camera. Check it to hide scanning entry points on such devices.
            public static var isSupported: Bool {
                AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
            }

            /// Starts the camera when access is granted, prompts when it is undetermined, and otherwise shows the
            /// permission-denied message. Shows the unsupported message when the device has no usable camera.
            private func startCameraIfPermitted() {
                guard cameraAccess.isCameraAvailable() else {
                    showUnavailableMessage(.unsupported)
                    return
                }

                switch cameraAccess.authorizationStatus() {
                    case .authorized:
                        showUnavailableMessage(barcodeScanner.isInterrupted ? .interrupted : nil)
                        barcodeScanner.start()
                    case .notDetermined:
                        requestCameraAccess()
                    case .denied,
                         .restricted:
                        showUnavailableMessage(.permissionDenied)
                    @unknown default:
                        showUnavailableMessage(.permissionDenied)
                }
            }

            /// Prompts for camera access once, then starts the camera if the view is still on screen, or shows the
            /// permission-denied message.
            private func requestCameraAccess() {
                guard accessRequest == nil else {
                    return
                }
                let requestAccess = cameraAccess.requestAccess
                accessRequest = Task { [weak self] in
                    let isGranted = await requestAccess()
                    guard let self else {
                        return
                    }
                    accessRequest = nil
                    guard state != .finished else {
                        return
                    }
                    if isGranted {
                        showUnavailableMessage(nil)
                        // If the view left the screen during the prompt, the camera starts when it next appears.
                        if viewIfLoaded?.window != nil {
                            barcodeScanner.start()
                        }
                    } else {
                        showUnavailableMessage(.permissionDenied)
                    }
                }
            }

            /// Retries the camera when the app becomes active while the permission-denied message is visible,
            /// so access granted in Settings resumes scanning.
            @objc private func applicationDidBecomeActive() {
                guard unavailableReason == .permissionDenied, viewIfLoaded?.window != nil, state != .finished else {
                    return
                }
                startCameraIfPermitted()
            }

            /// Shows a message while the system interrupts the camera, and removes it afterwards.
            private func interruptionDidChange() {
                if barcodeScanner.isInterrupted {
                    showUnavailableMessage(.interrupted)
                } else if unavailableReason == .interrupted {
                    showUnavailableMessage(nil)
                }
            }

            /// Shows the message for `reason` over the camera feed, or removes it when `reason` is `nil`.
            ///
            /// The camera stops, except during an interruption, after which the system resumes it.
            /// - Parameter reason: Why the scanner cannot scan, or `nil` when it can.
            private func showUnavailableMessage(_ reason: BarcodeScannerUnavailableView.Reason?) {
                guard reason != unavailableReason else {
                    return
                }
                unavailableReason = reason
                switch reason {
                    case .permissionDenied,
                         .unsupported:
                        barcodeScanner.stop()
                    case .interrupted,
                         nil:
                        break
                }
                updateUnavailableMessage()
            }

            /// Adds, updates, or removes the hosted message so it matches ``unavailableReason`` and ``themeDefinition``.
            private func updateUnavailableMessage() {
                guard let unavailableReason else {
                    unavailableHost?.removeViewAndControllerFromParentViewController()
                    unavailableHost = nil
                    return
                }

                let message = AnyView(
                    BarcodeScannerUnavailableView(reason: unavailableReason) { [weak self] in
                        self?.openSettings()
                    }
                    .environment(\.themeDefinition, themeDefinition)
                )
                if let unavailableHost {
                    unavailableHost.rootView = message
                    return
                }

                let host = UIHostingController(rootView: message)
                addChildViewController(host, toContainerView: view)
                host.view.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate {
                    host.view.pinned(to: view)
                }
                unavailableHost = host
            }

            /// Opens the app's page in the Settings app.
            private func openSettings() {
                guard let url = URL(string: UIApplication.openSettingsURLString) else {
                    return
                }
                view.window?.windowScene?.open(url, options: nil)
            }
        }

        // MARK: QR Code Handling
        extension BarcodeScannerViewController {

            /// Handles the scanned value from the barcode scanner.
            /// - Parameter value: A tuple containing the scanned code string and its object type.
            private func handle(_ value: (String, AVMetadataObject.ObjectType)) {
                isAwaitingResultReset = true
                callback(value.0, value.1)
            }

            /// Resumes detection after the caller clears a delivered result.
            ///
            /// Does nothing unless a code was delivered since the last reset, or when the applied state is
            /// `.suspended` or `.finished`. Off screen, detection resumes when the view appears. The same code can be
            /// scanned again after a reset.
            func resultDidReset() {
                guard isAwaitingResultReset else {
                    return
                }
                isAwaitingResultReset = false

                guard isOnScreen, state == .pristine || state == .scanning else {
                    return
                }
                barcodeScanner.resetLastScan()
                barcodeScanner.resume()
            }
        }

        // MARK: BarcodeScannerViewDelegate
        extension BarcodeScannerViewController: BarcodeScannerViewDelegate {
            /// Specifies the metadata object types supported by the scanner.
            /// - Parameter output: The `AVCaptureMetadataOutput` instance.
            /// - Returns: ``supportedTypes``, or every barcode type `output` can detect when it is `nil`.
            public nonisolated func supportedObjectTypes(_ output: AVCaptureMetadataOutput) -> [AVMetadataObject.ObjectType] {
                requestedTypes.withLock { $0 } ?? BarcodeScannerView.barcodeTypes(in: output.availableMetadataObjectTypes)
            }

            /// Called when a QR code is successfully scanned.
            /// Suspends the scanner before processing the scanned code, so only one code is delivered per scan, unless the scanner
            /// model has a ``BarcodeScannerView/Model`` `repeatCooldown`: a continuous scanner keeps scanning and delivers every code.
            /// - Parameters:
            ///   - code: The string value of the scanned code.
            ///   - type: The `AVMetadataObject.ObjectType` of the scanned code.
            ///   - rect: The `CGRect` in the preview layer that encloses the scanned code.
            ///   - path: The `UIBezierPath` representing the boundaries of the scanned code.
            public func onCodeScanned(_ code: String, type: AVMetadataObject.ObjectType, rect: CGRect, path: UIBezierPath) {
                if barcodeScanner.isContinuous {
                    callback(code, type)
                    return
                }
                barcodeScanner.suspend()
                handle((code, type))
            }

        }
    #endif

#endif
