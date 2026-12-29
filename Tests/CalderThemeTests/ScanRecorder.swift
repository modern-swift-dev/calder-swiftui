#if canImport(UIKit) && canImport(Vision) && !os(visionOS) && !os(watchOS)
    import AVFoundation
    @testable import CalderTheme
    import UIKit

    /// Records the codes a scanner view reports and the feedback it gives.
    @MainActor final class ScanRecorder: BarcodeScannerViewDelegate {
        private(set) var codes: [String] = []
        private(set) var hapticCount = 0
        private(set) var announcements: [String] = []

        var feedback: BarcodeScannerFeedback {
            BarcodeScannerFeedback(
                haptic: { self.hapticCount += 1 },
                announce: { self.announcements.append($0) }
            )
        }

        nonisolated func supportedObjectTypes(_: AVCaptureMetadataOutput) -> [AVMetadataObject.ObjectType] {
            [.qr]
        }

        func onCodeScanned(_ code: String, type _: AVMetadataObject.ObjectType, rect _: CGRect, path _: UIBezierPath) {
            codes.append(code)
        }
    }
#endif
