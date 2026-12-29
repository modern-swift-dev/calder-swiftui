#if os(iOS)
    import AVFoundation
    @testable import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    /// Changes the options of a ``BarcodeScanner`` that is already on screen.
    @Suite(.serialized)
    @MainActor struct BarcodeScannerOptionUpdateTests {
        @Test func `a pinched zoom survives updates without a zoom binding`() throws {
            let host = try HostedScanner(BarcodeScanner(result: .constant(nil), state: .scanning))
            defer { host.close() }
            let device = makeDevice()
            host.view.attach(device)
            host.view.pinch(scale: 1, state: .began)
            host.view.pinch(scale: 3, state: .changed)
            #expect(device.videoZoomFactor == 3)

            host.render(BarcodeScanner(result: .constant(.init(payload: "code", type: .qr)), state: .scanning))

            #expect(device.videoZoomFactor == 3)
        }

        @Test func `a zoom binding can go back to its value from before a pinch`() throws {
            var zoom: CGFloat = 1
            func scanner() -> BarcodeScanner {
                let binding = Binding<CGFloat>(
                    get: { MainActor.assumeIsolated { zoom } },
                    set: { value in MainActor.assumeIsolated { zoom = value } }
                )
                return BarcodeScanner(result: .constant(nil), state: .scanning, zoomFactor: binding)
            }
            let host = try HostedScanner(scanner())
            defer { host.close() }
            let device = makeDevice()
            host.view.attach(device)
            host.view.pinch(scale: 1, state: .began)
            host.view.pinch(scale: 3, state: .changed)
            #expect(zoom == 3)
            // The write to the binding updates the parent view.
            host.render(scanner())
            #expect(device.videoZoomFactor == 3)

            zoom = 1
            host.render(scanner())

            #expect(device.videoZoomFactor == 1)
        }

        @Test func `changed supported types reach the capture session`() async throws {
            let host = try HostedScanner(BarcodeScanner(result: .constant(nil), state: .scanning, supportedTypes: [.qr]))
            defer { host.close() }

            host.render(BarcodeScanner(result: .constant(nil), state: .scanning, supportedTypes: [.ean13]))

            // The scanner asks for the types on its session queue.
            let controller = host.controller
            let types = await Task.detached { controller.supportedObjectTypes(AVCaptureMetadataOutput()) }.value
            #expect(types == [.ean13])
            #expect(controller.supportedTypes == [.ean13])
        }

        @Test func `the feedback options can be changed`() throws {
            let host = try HostedScanner(BarcodeScanner(state: .scanning) { _ in })
            defer { host.close() }
            let recorder = ScanRecorder()
            host.view.feedback = recorder.feedback

            host.render(BarcodeScanner(state: .scanning, hapticFeedback: false, announcesScans: false) { _ in })
            host.scan("a")
            #expect(recorder.hapticCount == 0)
            #expect(recorder.announcements.isEmpty)

            host.render(BarcodeScanner(state: .scanning, hapticFeedback: true, announcesScans: true) { _ in })
            host.scan("b")
            #expect(recorder.hapticCount == 1)
            #expect(recorder.announcements == ["Scanned b"])
        }

        @Test func `a changed cooldown applies to codes already reported`() throws {
            let host = try HostedScanner(BarcodeScanner(state: .scanning, cooldown: .seconds(10)) { _ in })
            defer { host.close() }
            var now = ContinuousClock.now
            host.view.now = { now }
            #expect(host.view.shouldDeliver("a"))
            now += .seconds(3)

            host.render(BarcodeScanner(state: .scanning, cooldown: .seconds(5)) { _ in })
            #expect(!host.view.shouldDeliver("a"))
            now += .seconds(2)
            #expect(host.view.shouldDeliver("a"))
        }

        @Test func `a scanner can switch between one result and continuous scanning`() throws {
            var scanned: [String] = []
            var result: BarcodeScanner.ScanResult?
            let binding = Binding<BarcodeScanner.ScanResult?>(
                get: { MainActor.assumeIsolated { result } },
                set: { value in MainActor.assumeIsolated { result = value } }
            )
            let host = try HostedScanner(BarcodeScanner(result: binding, state: .scanning))
            defer { host.close() }

            host.render(BarcodeScanner(state: .scanning) { scanned.append($0.payload) })
            host.scan("a")
            host.scan("b")
            #expect(scanned == ["a", "b"])

            host.render(BarcodeScanner(result: binding, state: .scanning))
            host.scan("c")
            host.scan("d")
            #expect(result?.payload == "c")
        }

        private func makeDevice() -> BarcodeScannerTorchTests.FakeCaptureDevice {
            let device = BarcodeScannerTorchTests.FakeCaptureDevice()
            device.maxAvailableVideoZoomFactor = 5
            return device
        }

        /// Hosts a scanner in a window.
        @MainActor private final class HostedScanner {
            private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
            private let host: UIHostingController<BarcodeScanner>
            let controller: BarcodeScannerViewController

            var view: BarcodeScannerView {
                controller.barcodeScanner
            }

            init(_ scanner: BarcodeScanner) throws {
                host = UIHostingController(rootView: scanner)
                window.rootViewController = host
                window.makeKeyAndVisible()
                host.view.layoutIfNeeded()
                controller = try #require(host.children.compactMap { $0 as? BarcodeScannerViewController }.first)
            }

            /// Replaces the scanner, as an update of its parent view does.
            func render(_ scanner: BarcodeScanner) {
                host.rootView = scanner
                host.view.setNeedsLayout()
                host.view.layoutIfNeeded()
            }

            func scan(_ code: String) {
                view.deliverScannedCode(code, type: .qr, rect: .zero, path: UIBezierPath())
            }

            func close() {
                window.isHidden = true
            }
        }
    }
#endif
