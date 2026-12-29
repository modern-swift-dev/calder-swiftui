#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if os(iOS)
        import AVFoundation
        @testable import CalderTheme
        import SwiftUI
        import Testing
        import UIKit

        @Suite(.serialized)
        @MainActor struct BarcodeScannerViewControllerTests {

            @Test func `only the first of several codes in frame is delivered`() {
                let controller = BarcodeScannerViewController()
                var delivered: [String] = []
                controller.callback = { code, _ in delivered.append(code) }

                controller.barcodeScanner.deliverScannedCode("first", type: .qr, rect: .zero, path: UIBezierPath())
                controller.barcodeScanner.deliverScannedCode("second", type: .qr, rect: .zero, path: UIBezierPath())

                #expect(delivered == ["first"])
                #expect(controller.barcodeScanner.isSuspended)
            }

            @Test func `undetermined permission prompts the user`() async throws {
                let access = FakeCameraAccess(status: .notDetermined, grantsAccess: true)
                let controller = BarcodeScannerViewController()
                controller.cameraAccess = access.access

                let window = present(controller)
                try await waitUntil { access.requestCount == 1 && access.status == .authorized }

                #expect(access.requestCount == 1)
                #expect(controller.unavailableReason == nil)
                window.isHidden = true
            }

            @Test(arguments: [AVAuthorizationStatus.denied, .restricted])
            func `denied permission shows the settings message`(status: AVAuthorizationStatus) {
                let access = FakeCameraAccess(status: status, grantsAccess: false)
                let controller = BarcodeScannerViewController()
                controller.cameraAccess = access.access

                let window = present(controller)

                #expect(controller.unavailableReason == .permissionDenied)
                #expect(access.requestCount == 0)
                window.isHidden = true
            }

            @Test func `declining the prompt shows the settings message`() async throws {
                let access = FakeCameraAccess(status: .notDetermined, grantsAccess: false)
                let controller = BarcodeScannerViewController()
                controller.cameraAccess = access.access

                let window = present(controller)
                try await waitUntil { controller.unavailableReason != nil }

                #expect(controller.unavailableReason == .permissionDenied)
                window.isHidden = true
            }

            @Test func `granting permission later resumes scanning`() {
                let access = FakeCameraAccess(status: .denied, grantsAccess: false)
                let controller = BarcodeScannerViewController()
                controller.cameraAccess = access.access
                let window = present(controller)
                #expect(controller.unavailableReason == .permissionDenied)

                access.status = .authorized
                NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

                #expect(controller.unavailableReason == nil)
                window.isHidden = true
            }

            @Test func `missing camera shows the unsupported message without prompting`() {
                let access = FakeCameraAccess(status: .notDetermined, grantsAccess: true, hasCamera: false)
                let controller = BarcodeScannerViewController()
                controller.cameraAccess = access.access

                let window = present(controller)

                #expect(controller.unavailableReason == .unsupported)
                #expect(access.requestCount == 0)
                window.isHidden = true
            }

            @Test func `coming back to a scanner with a result shows the preview without scanning`() async throws {
                let access = FakeCameraAccess(status: .authorized, grantsAccess: true)
                let tabs = try ScannerTab(access: access)
                defer { tabs.close() }
                tabs.scan("first")
                #expect(tabs.result?.payload == "first")

                tabs.isScannerSelected = false
                try await waitUntil { !tabs.isScannerOnScreen }
                let cameraStarts = access.statusChecks
                tabs.isScannerSelected = true
                try await waitUntil { tabs.isScannerOnScreen && access.statusChecks > cameraStarts }
                tabs.scan("second")
                #expect(tabs.result?.payload == "first")

                tabs.result = nil
                tabs.scan("third")
                #expect(tabs.result?.payload == "third")
            }

            @Test func `a result reset while the scanner is off screen lets it scan when it comes back`() async throws {
                let tabs = try ScannerTab(access: FakeCameraAccess(status: .authorized, grantsAccess: true))
                defer { tabs.close() }
                tabs.scan("first")

                tabs.isScannerSelected = false
                try await waitUntil { !tabs.isScannerOnScreen }
                tabs.result = nil
                tabs.scan("hidden")
                #expect(tabs.result == nil)

                tabs.isScannerSelected = true
                try await waitUntil { tabs.isScannerOnScreen }
                tabs.scan("second")
                #expect(tabs.result?.payload == "second")
            }

            @Test func `changing the state to scanning off screen waits for the scanner to appear`() async throws {
                let access = FakeCameraAccess(status: .notDetermined, grantsAccess: true)
                let tabs = try ScannerTab(state: .finished, access: access)
                defer { tabs.close() }
                tabs.isScannerSelected = false
                try await waitUntil { !tabs.isScannerOnScreen }

                tabs.state = .scanning
                tabs.scan("hidden")
                #expect(access.statusChecks == 0)
                #expect(tabs.result == nil)

                tabs.isScannerSelected = true
                try await waitUntil { access.requestCount == 1 }
                tabs.scan("code")
                #expect(tabs.result?.payload == "code")
            }

            @Test(arguments: [true, false])
            func `pausing the scanner off screen keeps it paused when it appears`(isFinished: Bool) async throws {
                let tabs = try ScannerTab(access: FakeCameraAccess(status: .authorized, grantsAccess: true))
                defer { tabs.close() }
                tabs.isScannerSelected = false
                try await waitUntil { !tabs.isScannerOnScreen }

                tabs.state = isFinished ? .finished : .suspended
                tabs.isScannerSelected = true
                try await waitUntil { tabs.isScannerOnScreen }
                tabs.scan("code")

                #expect(tabs.result == nil)
            }

            @Test func `start scans the next code after a delivered one`() {
                let controller = BarcodeScannerViewController()
                var delivered: [String] = []
                controller.callback = { code, _ in delivered.append(code) }
                let window = present(controller)
                defer { window.isHidden = true }
                controller.barcodeScanner.deliverScannedCode("first", type: .qr, rect: .zero, path: UIBezierPath())

                controller.start()
                controller.barcodeScanner.deliverScannedCode("second", type: .qr, rect: .zero, path: UIBezierPath())

                #expect(delivered == ["first", "second"])
            }

            /// Hosts a ``BarcodeScanner`` in the first of two tabs.
            @MainActor fileprivate final class ScannerTab {
                @Observable final class Model {
                    var state: BarcodeScanner.State
                    var result: BarcodeScanner.ScanResult?
                    var isScannerSelected = true

                    init(state: BarcodeScanner.State) {
                        self.state = state
                    }
                }

                struct Content: View {
                    @Bindable var model: Model

                    var body: some View {
                        TabView(selection: $model.isScannerSelected) {
                            BarcodeScanner(result: $model.result, state: model.state)
                                .tag(true)
                            Text(verbatim: "Other")
                                .tag(false)
                        }
                    }
                }

                private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
                private let host: UIHostingController<Content>
                private let model: Model
                private let controller: BarcodeScannerViewController

                var state: BarcodeScanner.State {
                    get { model.state }
                    set { update { model.state = newValue } }
                }

                var result: BarcodeScanner.ScanResult? {
                    get { model.result }
                    set { update { model.result = newValue } }
                }

                var isScannerSelected: Bool {
                    get { model.isScannerSelected }
                    set { update { model.isScannerSelected = newValue } }
                }

                var isScannerOnScreen: Bool {
                    controller.view.window != nil
                }

                init(state: BarcodeScanner.State = .scanning, access: FakeCameraAccess) throws {
                    model = Model(state: state)
                    host = UIHostingController(rootView: Content(model: model))
                    window.rootViewController = host
                    window.makeKeyAndVisible()
                    host.view.layoutIfNeeded()
                    controller = try #require(Self.scanner(in: host))
                    controller.cameraAccess = access.access
                }

                func scan(_ code: String) {
                    update {
                        controller.barcodeScanner.deliverScannedCode(code, type: .qr, rect: .zero, path: UIBezierPath())
                    }
                }

                func close() {
                    window.isHidden = true
                }

                /// Runs `change` and applies the SwiftUI updates it causes.
                private func update(_ change: () -> Void) {
                    change()
                    host.view.setNeedsLayout()
                    host.view.layoutIfNeeded()
                }

                private static func scanner(in parent: UIViewController) -> BarcodeScannerViewController? {
                    for child in parent.children {
                        if let scanner = child as? BarcodeScannerViewController ?? scanner(in: child) {
                            return scanner
                        }
                    }
                    return nil
                }
            }

            private func present(_ controller: UIViewController) -> UIWindow {
                let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
                window.rootViewController = controller
                window.makeKeyAndVisible()
                controller.view.layoutIfNeeded()
                return window
            }

            private func waitUntil(_ condition: () -> Bool) async throws {
                for _ in 0 ..< 100 where !condition() {
                    try await Task.sleep(for: .milliseconds(10))
                }
                try #require(condition())
            }

            /// A camera-access fake whose authorization status the test controls.
            @MainActor fileprivate final class FakeCameraAccess {
                var status: AVAuthorizationStatus
                let grantsAccess: Bool
                let hasCamera: Bool
                private(set) var requestCount = 0
                /// How often the scanner checked the status, which it does each time it starts the camera.
                private(set) var statusChecks = 0

                init(status: AVAuthorizationStatus, grantsAccess: Bool, hasCamera: Bool = true) {
                    self.status = status
                    self.grantsAccess = grantsAccess
                    self.hasCamera = hasCamera
                }

                var access: BarcodeScannerCameraAccess {
                    BarcodeScannerCameraAccess(
                        isCameraAvailable: { self.hasCamera },
                        authorizationStatus: {
                            self.statusChecks += 1
                            return self.status
                        },
                        requestAccess: {
                            self.requestCount += 1
                            self.status = self.grantsAccess ? .authorized : .denied
                            return self.grantsAccess
                        }
                    )
                }
            }
        }
    #endif

#endif
