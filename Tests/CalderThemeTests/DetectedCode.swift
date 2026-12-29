#if canImport(UIKit) && canImport(Vision) && !os(visionOS) && !os(watchOS)
    import AVFoundation
    import Testing

    /// A QR code detected in a frame.
    final class DetectedCode: AVMetadataMachineReadableCodeObject {
        private var value = ""

        override var stringValue: String? {
            value
        }

        override var type: AVMetadataObject.ObjectType {
            .qr
        }

        /// Creates a detected code. AVFoundation hides the initializer of metadata objects from Swift.
        static func make(_ value: String) throws -> DetectedCode {
            let code = try #require((DetectedCode.self as NSObject.Type).init() as? DetectedCode)
            code.value = value
            return code
        }
    }
#endif
