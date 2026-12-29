#if canImport(UIKit) && !os(watchOS)
    import CoreGraphics
    import Testing
    import UIKit

    /// A 40 × 20 pixel test image whose stored top-left quarter has its own colour, so its orientation is visible.
    struct CornerImage {

        /// A quarter of an image as it is displayed.
        enum Corner: CaseIterable {
            case topLeft
            case topRight
            case bottomLeft
            case bottomRight

            /// The pixel in the middle of this quarter of `bitmap`.
            func pixel(in bitmap: RGBABitmap) -> RGBABitmap.Pixel {
                let left = bitmap.width / 4
                let right = bitmap.width * 3 / 4
                let top = bitmap.height / 4
                let bottom = bitmap.height * 3 / 4
                return switch self {
                    case .topLeft: bitmap.pixel(x: left, y: top)
                    case .topRight: bitmap.pixel(x: right, y: top)
                    case .bottomLeft: bitmap.pixel(x: left, y: bottom)
                    case .bottomRight: bitmap.pixel(x: right, y: bottom)
                }
            }
        }

        /// One orientation, with where and at which pixel size it displays the image.
        struct Placement: CustomTestStringConvertible {
            let orientation: UIImage.Orientation
            let corner: Corner
            let width: Int
            let height: Int

            var testDescription: String {
                "orientation \(orientation.rawValue)"
            }
        }

        /// Every orientation, as defined by the EXIF orientations 1 to 8.
        static let placements = [
            Placement(orientation: .up, corner: .topLeft, width: 40, height: 20),
            Placement(orientation: .upMirrored, corner: .topRight, width: 40, height: 20),
            Placement(orientation: .down, corner: .bottomRight, width: 40, height: 20),
            Placement(orientation: .downMirrored, corner: .bottomLeft, width: 40, height: 20),
            Placement(orientation: .leftMirrored, corner: .topLeft, width: 20, height: 40),
            Placement(orientation: .right, corner: .topRight, width: 20, height: 40),
            Placement(orientation: .rightMirrored, corner: .bottomRight, width: 20, height: 40),
            Placement(orientation: .left, corner: .bottomLeft, width: 20, height: 40)
        ]

        /// Creates the image, with an alpha channel unless `opaque` is `true`.
        static func make(
            corner: UIColor,
            rest: UIColor,
            opaque: Bool = false,
            scale: CGFloat = 1,
            orientation: UIImage.Orientation = .up
        ) throws -> UIImage {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = opaque
            format.preferredRange = .standard
            let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20), format: format).image { context in
                rest.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 40, height: 20))
                corner.setFill()
                context.cgContext.setBlendMode(.copy)
                context.cgContext.fill(CGRect(x: 0, y: 0, width: 20, height: 10))
            }
            return try UIImage(cgImage: #require(image.cgImage), scale: scale, orientation: orientation)
        }
    }
#endif
