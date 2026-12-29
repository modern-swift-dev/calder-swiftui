#if os(iOS)
    import AVFoundation
    @testable import CalderTheme
    import Synchronization
    import Testing
    import UIKit

    /// Posts the notifications of a capture session, which Simulator can't cause without a camera.
    @Suite(.serialized)
    @MainActor struct BarcodeScannerSessionEventTests {
        // Simulator also posts a runtime error of its own shortly after a session gets a preview. It doesn't change the
        // expected counts, because the scanner restarts a session only once until it has started.

        @Test func `the scanner restarts its session once after runtime errors`() async throws {
            let view = BarcodeScannerView(model: .init(crossHairImage: UIImage(), isTorchOn: true))
            let device = BarcodeScannerTorchTests.FakeCaptureDevice()
            let session = FakeSession()
            view.attach(device, session: session)
            #expect(session.startCount == 0)
            try device.setTorch(on: false)

            NotificationCenter.default.post(name: AVCaptureSession.runtimeErrorNotification, object: session)
            NotificationCenter.default.post(name: AVCaptureSession.runtimeErrorNotification, object: session)
            // The scanner handles the notifications in order, so the torch shows that it has handled both errors.
            NotificationCenter.default.post(name: AVCaptureSession.interruptionEndedNotification, object: session)
            try await waitUntil { device.isTorchActive && session.startCount > 0 }
            #expect(session.startCount == 1)

            NotificationCenter.default.post(name: AVCaptureSession.didStartRunningNotification, object: session)
            NotificationCenter.default.post(name: AVCaptureSession.runtimeErrorNotification, object: session)
            try await waitUntil { session.startCount == 2 }
        }

        @Test func `start restarts a session that failed again`() async throws {
            let view = BarcodeScannerView(model: .init(crossHairImage: UIImage()))
            let session = FakeSession()
            view.attach(BarcodeScannerTorchTests.FakeCaptureDevice(), session: session)
            NotificationCenter.default.post(name: AVCaptureSession.runtimeErrorNotification, object: session)
            try await waitUntil { session.startCount == 1 }

            view.start()

            try await waitUntil { session.startCount == 2 }
        }

        @Test(arguments: [AVCaptureSession.didStartRunningNotification, AVCaptureSession.interruptionEndedNotification])
        func `the torch is applied again when the camera starts or comes back`(name: Notification.Name) async throws {
            let view = BarcodeScannerView(model: .init(crossHairImage: UIImage(), isTorchOn: true))
            let device = BarcodeScannerTorchTests.FakeCaptureDevice()
            let session = FakeSession()
            view.attach(device, session: session)
            // The system turns the torch off.
            try device.setTorch(on: false)

            NotificationCenter.default.post(name: name, object: session)

            try await waitUntil { device.isTorchActive }
        }

        @Test func `an interruption shows a message until it ends`() async throws {
            let controller = makeController()
            let window = present(controller)
            defer { window.isHidden = true }
            let session = FakeSession()
            controller.barcodeScanner.attach(BarcodeScannerTorchTests.FakeCaptureDevice(), session: session)

            interrupt(session, reason: .videoDeviceNotAvailableWithMultipleForegroundApps)
            try await waitUntil { controller.unavailableReason == .interrupted }

            // The preview stays, because the system resumes the session.
            #expect(previewLayer(of: controller.barcodeScanner)?.session === session)
            NotificationCenter.default.post(name: AVCaptureSession.interruptionEndedNotification, object: session)
            try await waitUntil { controller.unavailableReason == nil }
        }

        @Test func `the message stays when the interrupted scanner is started again`() async throws {
            let controller = makeController()
            let window = present(controller)
            defer { window.isHidden = true }
            let session = FakeSession()
            controller.barcodeScanner.attach(BarcodeScannerTorchTests.FakeCaptureDevice(), session: session)
            interrupt(session, reason: .videoDeviceInUseByAnotherClient)
            try await waitUntil { controller.unavailableReason == .interrupted }

            controller.start()

            #expect(controller.unavailableReason == .interrupted)
        }

        @Test func `stopping an interrupted scanner removes the message`() async throws {
            let controller = makeController()
            let window = present(controller)
            defer { window.isHidden = true }
            let session = FakeSession()
            controller.barcodeScanner.attach(BarcodeScannerTorchTests.FakeCaptureDevice(), session: session)
            interrupt(session, reason: .videoDeviceInUseByAnotherClient)
            try await waitUntil { controller.unavailableReason == .interrupted }

            controller.stop()

            #expect(controller.unavailableReason == nil)
        }

        @Test func `going to the background shows no message`() async throws {
            let controller = makeController()
            let window = present(controller)
            defer { window.isHidden = true }
            let device = BarcodeScannerTorchTests.FakeCaptureDevice()
            controller.isTorchOn = true
            let session = FakeSession()
            controller.barcodeScanner.attach(device, session: session)
            try device.setTorch(on: false)

            interrupt(session, reason: .videoDeviceNotAvailableInBackground)
            // The scanner handles the notifications in order, so the torch shows that it has handled the interruption.
            NotificationCenter.default.post(name: AVCaptureSession.didStartRunningNotification, object: session)
            try await waitUntil { device.isTorchActive }

            #expect(controller.unavailableReason == nil)
        }

        private func makeController() -> BarcodeScannerViewController {
            let controller = BarcodeScannerViewController()
            controller.cameraAccess = BarcodeScannerCameraAccess(
                isCameraAvailable: { true },
                authorizationStatus: { .authorized },
                requestAccess: { true }
            )
            return controller
        }

        private func present(_ controller: UIViewController) -> UIWindow {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            controller.view.layoutIfNeeded()
            return window
        }

        private func previewLayer(of view: BarcodeScannerView) -> AVCaptureVideoPreviewLayer? {
            view.layer.sublayers?.lazy.compactMap { $0 as? AVCaptureVideoPreviewLayer }.first
        }

        private func interrupt(_ session: AVCaptureSession, reason: AVCaptureSession.InterruptionReason) {
            NotificationCenter.default.post(
                name: AVCaptureSession.wasInterruptedNotification,
                object: session,
                userInfo: [AVCaptureSessionInterruptionReasonKey: NSNumber(value: reason.rawValue)]
            )
        }

        /// A session that records its starts, because Simulator can't start one without a camera.
        private final class FakeSession: AVCaptureSession, @unchecked Sendable {
            private let starts = Mutex(0)

            var startCount: Int {
                starts.withLock { $0 }
            }

            override func startRunning() {
                starts.withLock { $0 += 1 }
            }
        }

        private func waitUntil(_ condition: () -> Bool) async throws {
            for _ in 0 ..< 200 where !condition() {
                try await Task.sleep(for: .milliseconds(10))
            }
            try #require(condition())
        }
    }
#endif
