#if canImport(Darwin)
    #if canImport(UIKit) && !os(watchOS)
        import UIKit

        extension UIImage {

            /// Renders a new image with this image's size and scale, so also with its number of pixels.
            ///
            /// Draw this image with `draw(in:)` rather than drawing its `cgImage`, which ignores the orientation and
            /// the margins of a symbol.
            /// - Parameters:
            ///   - format: The renderer format; its scale is replaced with the scale of this image.
            ///   - actions: Draws the new image into the given context, whose origin is the top left of the given bounds.
            func rendering(format: UIGraphicsImageRendererFormat, actions: (CGContext, CGRect) -> Void) -> UIImage {
                format.scale = scale
                return UIGraphicsImageRenderer(size: size, format: format).image { context in
                    actions(context.cgContext, CGRect(origin: .zero, size: size))
                }
            }
        }
    #endif

#endif
