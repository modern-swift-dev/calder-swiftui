#if canImport(SwiftUI)
    #if os(iOS)
        import CalderUIKit
        import SFSafeSymbols
        import SwiftUI

        /// The themed message a barcode scanner shows instead of the camera feed when it cannot scan.
        struct BarcodeScannerUnavailableView: View {
            /// Why the scanner cannot scan.
            enum Reason: Equatable {
                /// The user denied camera access, or access is restricted.
                case permissionDenied
                /// The device has no camera or scanner support that can scan codes.
                case unsupported
                /// The system interrupted the camera, for example because several apps share the screen. It comes back by itself.
                case interrupted
            }

            @Environment(\.theme) private var theme

            /// Why the scanner cannot scan.
            let reason: Reason

            /// Opens the app's page in the Settings app. Used only for ``Reason/permissionDenied``.
            var openSettings: () -> Void = {}

            /// The message, which scrolls when it is taller than the scanner, for example at a large text size.
            var body: some View {
                ViewThatFits(in: .vertical) {
                    message
                    ScrollView {
                        message
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(theme.background1)
            }

            private var message: some View {
                VStack(spacing: .spacingMedium) {
                    switch reason {
                        case .permissionDenied:
                            MessageBox(
                                variant: .warn,
                                icon: Image(systemSymbol: .videoSlashFill),
                                title: LocalizedStringResource("barcodeScanner.permissionDenied.title", bundle: .module),
                                message: LocalizedStringResource("barcodeScanner.permissionDenied.message", bundle: .module)
                            )
                            Button(action: openSettings) {
                                Text(LocalizedStringResource("barcodeScanner.permissionDenied.openSettings", bundle: .module))
                            }
                            .buttonStyle(ThemedButtonStyle())
                        case .unsupported:
                            MessageBox(
                                variant: .info,
                                icon: Image(systemSymbol: .cameraFill),
                                title: LocalizedStringResource("barcodeScanner.unsupported.title", bundle: .module),
                                message: LocalizedStringResource("barcodeScanner.unsupported.message", bundle: .module)
                            )
                        case .interrupted:
                            MessageBox(
                                variant: .info,
                                icon: Image(systemSymbol: .videoSlashFill),
                                title: LocalizedStringResource("barcodeScanner.interrupted.title", bundle: .module),
                                message: LocalizedStringResource("barcodeScanner.interrupted.message", bundle: .module)
                            )
                    }
                }
                .padding(.spacingMedium)
                .frame(maxWidth: .infinity)
            }
        }
    #endif
#endif
