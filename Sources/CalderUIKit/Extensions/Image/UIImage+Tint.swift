#if canImport(Darwin)
    #if canImport(UIKit) && !os(watchOS)
        import Foundation
        import UIKit

        public extension UIImage {

            /// Tints an image with the specified color.
            ///
            /// The color covers the image as it is displayed and keeps the opacity of its pixels, so an image without
            /// an alpha channel is covered fully. The result has the image's scale and its orientation applied.
            /// - Parameter tintColor: The `UIColor` to apply as a tint.
            /// - Returns: A new `UIImage` with the applied tint, or `nil` if the image's `cgImage` is unavailable or its size is empty.
            func tint(_ tintColor: UIColor) -> UIImage? {
                guard size.width > 0, size.height > 0, cgImage != nil else {
                    return nil
                }
                return covering { context, bounds in
                    context.setFillColor(tintColor.cgColor)
                    context.fill(bounds)
                }
            }

            /// Tints an image using a linear gradient of specified colors.
            ///
            /// The gradient covers the image as it is displayed and keeps the opacity of its pixels, so an image
            /// without an alpha channel is covered fully. The result has the image's scale and its orientation applied.
            /// - Parameters:
            ///   - colors: An array of `UIColor` objects to use for the gradient. The gradient will transition between these colors.
            ///   - vertical: `true` to run the gradient from the top, where the first color is, to the bottom; `false` to run it from the left to the right. Defaults to `true`.
            /// - Returns: A new `UIImage` with the applied gradient tint. If the image has no `cgImage` or an empty size, or the gradient cannot be created, an empty `UIImage` is returned.
            func tintGradient(colors: [UIColor], vertical: Bool = true) -> UIImage {
                guard size.width > 0, size.height > 0, cgImage != nil else {
                    return UIImage()
                }
                let cgColors = colors.map(\.cgColor) as CFArray
                guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cgColors, locations: nil) else {
                    return UIImage()
                }

                let end = vertical ? CGPoint(x: 0, y: size.height) : CGPoint(x: size.width, y: 0)
                return covering { context, _ in
                    context.drawLinearGradient(gradient, start: .zero, end: end, options: .drawsAfterEndLocation)
                }
            }

            /// Replaces the colors of the image with what `cover` paints, keeping the opacity of every pixel.
            private func covering(_ cover: (CGContext, CGRect) -> Void) -> UIImage {
                rendering(format: .transparent()) { context, bounds in
                    draw(in: bounds)
                    context.setBlendMode(.sourceIn)
                    cover(context, bounds)
                }
            }
        }
    #endif

#endif
