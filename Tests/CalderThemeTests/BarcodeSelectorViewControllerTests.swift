#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if os(iOS) && !targetEnvironment(macCatalyst)
        @testable import CalderTheme
        import SwiftUI
        import Testing
        import UIKit
        import Vision
        import VisionKit

        @Suite(.serialized)
        @MainActor struct BarcodeSelectorViewControllerTests {

            @Test func `init sets defaults`() {
                let controller = BarcodeSelectorViewController()

                #expect(controller.modalPresentationStyle == .fullScreen)
                #expect(controller.highlightColor == .systemBlue)
                #expect(controller.scanDelegate == nil)
                #expect(controller.recognizedTypes == [.barcode(symbologies: [.qr])])
            }

            @Test func `availability flags can be read`() {
                _ = BarcodeSelectorViewController.isSupported
                _ = BarcodeSelectorViewController.isAvailable
            }

            @Test func `unsupported device shows the unsupported message instead of the scanner`() {
                let controller = BarcodeSelectorViewController()
                controller.isScannerSupported = false

                controller.loadViewIfNeeded()

                #expect(controller.unavailableReason == .unsupported)
                #expect(!controller.children.contains { $0 is DataScannerViewController })
            }

            @Test func `supported device without camera access shows the permission denied message`() {
                let controller = BarcodeSelectorViewController()
                controller.isScannerSupported = true
                controller.isScannerAvailable = false

                controller.loadViewIfNeeded()
                controller.start()

                #expect(controller.unavailableReason == .permissionDenied)
                #expect(!controller.children.contains { $0 is DataScannerViewController })
                #expect(controller.children.contains { $0 is UIHostingController<AnyView> })
            }

            @Test func `unsupported device keeps the unsupported message when access is also unavailable`() {
                let controller = BarcodeSelectorViewController()
                controller.isScannerSupported = false
                controller.isScannerAvailable = false

                controller.loadViewIfNeeded()

                #expect(controller.unavailableReason == .unsupported)
            }

            @Test func `available scanner shows no message`() {
                let controller = BarcodeSelectorViewController()
                controller.isScannerSupported = true
                controller.isScannerAvailable = true

                controller.loadViewIfNeeded()

                #expect(controller.unavailableReason == nil)
                #expect(controller.children.contains { $0 is DataScannerViewController })
            }

            @Test func `selector passes recognized types to its view controller`() throws {
                let types: Set<DataScannerViewController.RecognizedDataType> = [.barcode(symbologies: [.ean13])]
                let selector = BarcodeSelector(recognizedTypes: types, scannedCode: .constant(nil))

                let controller = try hostedController(for: selector)

                #expect(barcodeSymbologies(in: controller.recognizedTypes) == [.ean13])
            }

            @Test func `changing the recognized types on screen passes them to the view controller`() throws {
                let host = try HostedSelector(BarcodeSelector(recognizedTypes: [.barcode(symbologies: [.qr])], scannedCode: .constant(nil)))
                defer { host.close() }

                host.render(BarcodeSelector(recognizedTypes: [.barcode(symbologies: [.ean13])], scannedCode: .constant(nil)))

                #expect(barcodeSymbologies(in: host.controller.recognizedTypes) == [.ean13])
            }

            @Test func `changing the recognized types replaces the data scanner`() throws {
                let controller = BarcodeSelectorViewController()
                controller.isScannerSupported = true
                controller.isScannerAvailable = true
                controller.recognizedTypes = [.barcode(symbologies: [.qr])]
                controller.loadViewIfNeeded()

                controller.recognizedTypes = [.barcode(symbologies: [.ean13])]

                let scanners = controller.children.compactMap { $0 as? DataScannerViewController }
                #expect(scanners.count == 1)
                let scanner = try #require(scanners.first)
                #expect(barcodeSymbologies(in: scanner.recognizedDataTypes) == [.ean13])
                #expect(scanner.view.isDescendant(of: controller.view))
                #expect(scanner.delegate === controller)
            }

            @Test func `setting the same recognized types keeps the data scanner`() throws {
                let controller = BarcodeSelectorViewController()
                controller.isScannerSupported = true
                controller.isScannerAvailable = true
                controller.recognizedTypes = [.barcode(symbologies: [.qr, .ean13])]
                controller.loadViewIfNeeded()
                let scanner = try #require(controller.children.first { $0 is DataScannerViewController })

                controller.recognizedTypes = [.barcode(symbologies: [.qr, .ean13])]

                #expect(controller.children.first { $0 is DataScannerViewController } === scanner)
            }

            @Test func `a tapped code goes to the current binding`() throws {
                var first: (String, VNBarcodeSymbology?)?
                var second: (String, VNBarcodeSymbology?)?
                let host = try HostedSelector(BarcodeSelector(scannedCode: Binding(
                    get: { MainActor.assumeIsolated { first } },
                    set: { value in MainActor.assumeIsolated { first = value } }
                )))
                defer { host.close() }

                host.render(BarcodeSelector(scannedCode: Binding(
                    get: { MainActor.assumeIsolated { second } },
                    set: { value in MainActor.assumeIsolated { second = value } }
                )))
                host.controller.scanDelegate?.onBarcodeRecognized(host.controller, result: ("code", .qr))

                #expect(first == nil)
                #expect(second?.0 == "code")
            }

            @available(*, deprecated)
            @Test func `deprecated BarcodeSelecto names alias the selector controller and delegate`() {
                final class Delegate: BarcodeSelectoViewControllerDelegate {
                    var recognized: [String] = []

                    func onBarcodeRecognized(_ dataScanner: BarcodeSelectoViewController, result: (String, VNBarcodeSymbology?)) {
                        recognized.append(result.0)
                    }
                }

                let delegate = Delegate()
                let controller: BarcodeSelectorViewController = BarcodeSelectoViewController()
                controller.scanDelegate = delegate

                controller.scanDelegate?.onBarcodeRecognized(controller, result: ("123", .qr))

                #expect(delegate.recognized == ["123"])
            }

            /// `RecognizedDataType` equality ignores barcode symbologies, so read them through reflection.
            private func barcodeSymbologies(in types: Set<DataScannerViewController.RecognizedDataType>) -> Set<VNBarcodeSymbology> {
                Set(types.flatMap { type in
                    Mirror(reflecting: type).children.first { $0.label == "barcodeSymbologies" }?.value as? [VNBarcodeSymbology] ?? []
                })
            }

            private func hostedController(for selector: BarcodeSelector) throws -> BarcodeSelectorViewController {
                let host = try HostedSelector(selector)
                defer { host.close() }
                return host.controller
            }

            /// Hosts a selector in a window.
            @MainActor private final class HostedSelector {
                private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
                private let host: UIHostingController<BarcodeSelector>
                let controller: BarcodeSelectorViewController

                init(_ selector: BarcodeSelector) throws {
                    host = UIHostingController(rootView: selector)
                    window.rootViewController = host
                    window.makeKeyAndVisible()
                    host.view.layoutIfNeeded()
                    controller = try #require(host.children.compactMap { $0 as? BarcodeSelectorViewController }.first)
                }

                /// Replaces the selector, as an update of its parent view does.
                func render(_ selector: BarcodeSelector) {
                    host.rootView = selector
                    host.view.setNeedsLayout()
                    host.view.layoutIfNeeded()
                }

                func close() {
                    window.isHidden = true
                }
            }
        }
    #endif

#endif
