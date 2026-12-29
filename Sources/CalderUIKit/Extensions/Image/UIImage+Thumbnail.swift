#if canImport(Darwin)
    #if canImport(UIKit) && !os(watchOS)
        import Foundation
        import ImageIO
        import UIKit

        public extension UIImage {

            /// Creates an image from encoded image data, decoded directly at a reduced size with ImageIO.
            ///
            /// The thumbnail keeps the aspect ratio, applies the image's orientation, and has its longer side
            /// limited to the longer side of `newSize`, in pixels.
            /// - Parameters:
            ///   - data: The encoded image data, such as PNG or JPEG.
            ///   - newSize: The size the thumbnail must fit in; only its longer side is used.
            /// - Returns: `nil` if `data` isn't a decodable image, or if the longer side of `newSize` is below one pixel,
            ///   such as the size of a view before its layout.
            convenience init?(data: Data, thumbnailSize newSize: CGSize) {
                let maxPixelSize = max(newSize.width, newSize.height)
                // ImageIO ignores a limit below one pixel and decodes the image at its full size.
                guard maxPixelSize >= 1 else {
                    return nil
                }
                let data = data as CFData
                guard let source = CGImageSourceCreateWithData(data, nil) else {
                    return nil
                }

                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
                ]

                guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
                    return nil
                }
                self.init(cgImage: thumbnail)
            }

            /// Generate a thumbnail
            ///
            /// The image is drawn with `orientation` applied, so an orientation that swaps width and height is
            /// taken into account. The result uses the main screen's preferred scale and a transparent background.
            /// It has the standard range of colors: wide-gamut colors, such as those of a Display P3 photo, are
            /// reduced to sRGB.
            ///
            /// - Parameters:
            ///   - target: The size of the thumbnail, in points.
            ///   - keepAspectRatio: `true` to fit the whole image inside `target`, centred, preserving its aspect
            ///     ratio; `false` to stretch the whole image to fill `target`.
            ///   - orientation: The orientation to apply instead of the image's own orientation; ignored when the
            ///     image isn't backed by a `CGImage`.
            /// - Returns: The thumbnail.
            @MainActor func resize(_ target: CGSize, _ keepAspectRatio: Bool = true, _ orientation: UIImage.Orientation? = nil) -> UIImage {
                let orientedImage = scaledCopy(scale, orientation) ?? self

                var rect = CGRect(origin: .zero, size: target)
                if keepAspectRatio {
                    let imageSize = orientedImage.size
                    let imageScale: CGFloat = min(target.width / imageSize.width, target.height / imageSize.height)

                    let w: CGFloat = imageSize.width * imageScale
                    let h: CGFloat = imageSize.height * imageScale
                    rect = CGRect(x: (target.width - w) / 2, y: (target.height - h) / 2, width: w, height: h)
                }

                return Self.render(orientedImage, in: rect, canvasSize: target).withRenderingMode(renderingMode)
            }

            /// Generate a resize copy of the original picture, with the new size specified as an absolute value.
            ///
            /// The longer side of the image, after applying `orientation`, becomes `newSize` points. The result uses
            /// the main screen's preferred scale and the standard range of colors: wide-gamut colors, such as those of
            /// a Display P3 photo, are reduced to sRGB.
            ///
            /// - Parameters:
            ///   - newSize: The length of the longer side, in points.
            ///   - orientation: The orientation to apply instead of the image's own orientation.
            /// - Returns: The newly resized image. An image that isn't backed by a `CGImage`, such as one created from a `CIImage`, is resized too, but ignores `orientation`.
            @MainActor func resizeToFit(_ newSize: CGFloat, _ orientation: UIImage.Orientation? = nil) -> UIImage {
                let orientedImage = scaledCopy(scale, orientation) ?? self
                let imageSize = orientedImage.size
                let imageScale: CGFloat = newSize / max(imageSize.height, imageSize.width)
                let rect = CGRect(x: 0, y: 0, width: imageSize.width * imageScale, height: imageSize.height * imageScale)
                return Self.render(orientedImage, in: rect, canvasSize: rect.size).withRenderingMode(renderingMode)
            }

            /// Draws `image` into `rect` on a transparent canvas of `canvasSize` points at the main screen's preferred scale.
            @MainActor private static func render(_ image: UIImage, in rect: CGRect, canvasSize: CGSize) -> UIImage {
                let format = UIGraphicsImageRendererFormat.preferred()
                format.opaque = false
                format.preferredRange = .standard
                return UIGraphicsImageRenderer(size: canvasSize, format: format).image { _ in
                    image.draw(in: rect)
                }
            }

            /// Generate a scaled copy
            ///
            /// - parameter scale
            /// - Returns: The scaled image, or nil if cgImage is unavailable
            func scaledCopy(_ scale: CGFloat, _ orientation: UIImage.Orientation? = nil) -> UIImage? {
                guard let cgImage else {
                    return nil
                }
                return UIImage(
                    cgImage: cgImage,
                    scale: scale,
                    orientation: orientation ?? imageOrientation
                ).withRenderingMode(renderingMode)
            }
        }
    #endif

#endif
