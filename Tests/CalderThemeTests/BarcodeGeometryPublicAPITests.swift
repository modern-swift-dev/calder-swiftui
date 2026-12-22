#if os(iOS) || os(tvOS) || targetEnvironment(macCatalyst)
    import AVFoundation
    import CalderTheme
    import CalderUIKit
    import Testing
    import UIKit

    @MainActor struct BarcodeGeometryPublicAPITests {
        /// The calls are ambiguous, and don't compile, when both modules declare the geometry methods.
        @Test func `a client importing both modules can use the detected code geometry`() {
            let rect: (AVMetadataMachineReadableCodeObject, AVCaptureVideoPreviewLayer) -> CGRect = { $0.rect(in: $1) }
            let path: (AVMetadataMachineReadableCodeObject, AVCaptureVideoPreviewLayer) -> UIBezierPath = { $0.path(for: $1) }

            _ = (rect, path)
        }
    }
#endif
