#if canImport(SwiftUI)
    @testable import CalderTheme
    import CalderUIKit
    import Foundation
    import SwiftUI
    import Testing
    #if os(iOS)
        import AVFoundation
        import UIKit
    #endif

    @Suite(.serialized)
    @MainActor struct BarcodeLocalizationTests {
        @Test(arguments: [
            ("barcodeScanner.permissionDenied.title", "Camera access is off"),
            ("barcodeScanner.permissionDenied.message", "Allow camera access in Settings to scan codes."),
            ("barcodeScanner.permissionDenied.openSettings", "Open Settings"),
            ("barcodeScanner.unsupported.title", "Scanning unavailable"),
            ("barcodeScanner.unsupported.message", "This device cannot scan codes with its camera."),
            ("barcodeScanner.interrupted.title", "Camera paused"),
            (
                "barcodeScanner.interrupted.message",
                "Another app may be using the camera, or several apps are on screen. Scanning resumes when the camera is available again."
            ),
            ("barcodeGenerator.generationFailed", "Unable to generate barcode")
        ])
        func `barcode messages come from the package string catalog`(key: String, expected: String) {
            #expect(Bundle.module.localizedString(forKey: key, value: nil, table: nil) == expected)
        }

        #if os(iOS)
            @Test(arguments: [
                (BarcodeScannerUnavailableView.Reason.permissionDenied, "Camera access is off, Allow camera access in Settings to scan codes."),
                (.unsupported, "Scanning unavailable, This device cannot scan codes with its camera."),
                (
                    .interrupted,
                    "Camera paused, Another app may be using the camera, or several apps are on screen. Scanning resumes when the camera is available again."
                )
            ])
            func `unavailable view shows its message`(reason: BarcodeScannerUnavailableView.Reason, expected: String) {
                let labels = AccessibilityTree.elements(of: BarcodeScannerUnavailableView(reason: reason)).compactMap(\.label)

                #expect(labels.contains { $0.hasSuffix(expected) })
            }

            @Test func `scan announcement follows the environment's locale, also when it changes`() throws {
                func scanner(_ locale: String) -> some View {
                    BarcodeScanner(state: .scanning) { _ in }
                        .environment(\.locale, Locale(identifier: locale))
                }
                let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
                let host = UIHostingController(rootView: scanner("fr_FR"))
                window.rootViewController = host
                window.makeKeyAndVisible()
                defer { window.isHidden = true }
                host.view.layoutIfNeeded()
                let controller = try #require(host.children.compactMap { $0 as? BarcodeScannerViewController }.first)
                let recorder = ScanRecorder()
                controller.barcodeScanner.feedback = recorder.feedback

                controller.barcodeScanner.deliverScannedCode("first", type: .qr, rect: .zero, path: UIBezierPath())
                host.rootView = scanner("es_ES")
                host.view.setNeedsLayout()
                host.view.layoutIfNeeded()
                controller.barcodeScanner.deliverScannedCode("second", type: .qr, rect: .zero, path: UIBezierPath())

                #expect(recorder.announcements == ["Code scanné\u{A0}: first", "Código escaneado: second"])
            }

            @Test func `failed generator shows its message`() async {
                let model = BarcodeGeneratorView.Model(code: "Café", generator: .code128)
                await model.generate()

                let labels = AccessibilityTree.elements(of: BarcodeGeneratorView(model: model)).compactMap(\.label)

                #expect(labels.contains("Unable to generate barcode"))
            }
        #endif
    }
#endif
