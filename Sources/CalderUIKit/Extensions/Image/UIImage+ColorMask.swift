#if canImport(Darwin)
    #if canImport(UIKit) && !os(watchOS)
        import CalderStdLib
        import Foundation
        import UIKit

        /// A simple struct that allows to easily define a range of values for color masking.
        ///
        /// Two ranges are equal when their lower and upper bounds are equal. The type is `Sendable`.
        public struct ColorRange: Sendable, Equatable {
            private static let MIN = 0.cgf
            private static let MAX = 255.cgf
            private static let MAX_RANGE = Self.MIN ... Self.MAX

            /// The Lower Bound. Value between 0 and 255.
            public private(set) var lower: CGFloat = 0

            /// The Upper Bound. Value between 0 and 255.
            public private(set) var upper: CGFloat = 0

            /// The 8-bit components, multiplied by `alpha`, of the colors in this range.
            ///
            /// The bounds are rounded like the components of a pixel. Filling rounds a component to the nearest value and
            /// antialiasing rounds it down, so both count as in range.
            fileprivate func premultiplied(by alpha: Int) -> ClosedRange<Int> {
                Int(lower.rounded()) * alpha / 255 ... (Int(upper.rounded()) * alpha + 127) / 255
            }

            /// Initializes a `ColorRange` with specified lower and upper bounds.
            /// - Parameters:
            ///   - lower: The lower range value, between 0 and 255.
            ///   - upper: The upper range value, between 0 and 255.
            public init(_ lower: CGFloat, _ upper: CGFloat) {
                precondition(lower <= upper)
                self.lower = Self.MAX_RANGE.clampedValue(lower)
                self.upper = Self.MAX_RANGE.clampedValue(upper)
            }
        }

        /// A convenience struct to define a trio of color ranges for color masking.
        ///
        /// Two values are equal when their red, green, and blue ranges are equal. The type is `Sendable`.
        public struct ColorRanges: Sendable, Equatable {
            private static let MIN = 0.cgf
            private static let MAX = 255.cgf
            private static let MAX_RANGE = Self.MIN ... Self.MAX

            /// Red Color Range.
            public private(set) var red = ColorRange(0, 255)

            /// Green Color Range.
            public private(set) var green = ColorRange(0, 255)

            /// Blue Color Range.
            public private(set) var blue = ColorRange(0, 255)

            /// Initializes a `ColorRanges` with individual red, green, and blue color ranges.
            /// - Parameters:
            ///   - red: The `ColorRange` for the red component.
            ///   - green: The `ColorRange` for the green component.
            ///   - blue: The `ColorRange` for the blue component.
            public init(red: ColorRange, green: ColorRange, blue: ColorRange) {
                self.red = red
                self.blue = blue
                self.green = green
            }

            /// Initializes a `ColorRanges` based on a single color with a fudging offset.
            ///
            /// The color's red, green, and blue components are converted to the 0–255 scale used by the ranges.
            /// - Parameters:
            ///   - color: The source `UIColor`.
            ///   - fuzz: The fudging offset, between 0 and 255, to apply to each color component's range. Defaults to 0.0.
            public init(_ color: UIColor, _ fuzz: CGFloat = 0.0) {
                self.init(color, color, fuzz)
            }

            /// Initializes a `ColorRanges` based on a lower and upper color with a fudging offset.
            ///
            /// The colors' red, green, and blue components are converted to the 0–255 scale used by the ranges.
            /// Each component range spans the smaller to the larger of the two colors' components, so the colors
            /// don't need to be ordered component by component.
            /// - Parameters:
            ///   - lower: One bound `UIColor`.
            ///   - upper: The other bound `UIColor`.
            ///   - fuzz: The fudging offset, between 0 and 255, to apply to the ranges. Defaults to 0.0.
            public init(_ lower: UIColor, _ upper: UIColor, _ fuzz: CGFloat = 0.0) {
                var (red1, green1, blue1, alpha1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                lower.getRed(&red1, green: &green1, blue: &blue1, alpha: &alpha1)

                var (red2, green2, blue2, alpha2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                upper.getRed(&red2, green: &green2, blue: &blue2, alpha: &alpha2)

                let adjustment = Self.MAX_RANGE.clampedValue(fuzz)
                red = Self.range(red1, red2, adjustment)
                green = Self.range(green1, green2, adjustment)
                blue = Self.range(blue1, blue2, adjustment)
            }

            /// A 0–255 range spanning two 0–1 color components, widened by `adjustment`.
            private static func range(_ component1: CGFloat, _ component2: CGFloat, _ adjustment: CGFloat) -> ColorRange {
                ColorRange(min(component1, component2) * MAX - adjustment, max(component1, component2) * MAX + adjustment)
            }
        }

        public extension UIGraphicsImageRendererFormat {
            /// Utility method that returns a transparent image renderer format.
            static func transparent() -> UIGraphicsImageRendererFormat {
                let value = UIGraphicsImageRendererFormat()
                value.opaque = false
                return value
            }

            /// Utility method that returns an opaque image renderer format.
            static func opaque() -> UIGraphicsImageRendererFormat {
                let value = UIGraphicsImageRendererFormat()
                value.opaque = true
                return value
            }
        }

        public extension UIImage {
            /// Renders an image without its alpha channel, removing any transparency.
            ///
            /// The result has the image's scale and its orientation applied. Wide-gamut colors, such as those of a
            /// Display P3 photo, are kept.
            /// - Returns: A new `UIImage` with a fully opaque background.
            func withNoAlphaChannel() -> UIImage {
                // The format of the image itself keeps its color space.
                let format = imageRendererFormat
                format.opaque = true
                return rendering(format: format) { _, bounds in
                    draw(in: bounds)
                }
            }

            /// Masks specific colors within an image with a substitute color.
            ///
            /// Pixels whose red, green, and blue components, on a 0–255 scale, all fall within `range` are
            /// replaced with `color` and keep their opacity. Other pixels are unchanged. The bounds of `range` are
            /// rounded to whole numbers, like the components of a pixel. A translucent pixel is compared by its own
            /// color, not by how it looks over a background; the more transparent it is, the less precise its color is.
            ///
            /// The result has the image's scale and its orientation applied.
            /// - Parameters:
            ///   - color: The `UIColor` to use as the substitute for the masked range.
            ///   - range: The `ColorRanges` defining the color components to be masked.
            /// - Returns: A new `UIImage` with the specified colors masked, or `nil` if the image's `cgImage` is unavailable.
            func withColorMasked(_ color: UIColor, _ range: ColorRanges) -> UIImage? {
                guard let cgImage else {
                    return nil
                }
                // The format of a wide-gamut image keeps its color space; the default one depends on the screen.
                let format = cgImage.colorSpace?.isWideGamutRGB == true ? imageRendererFormat : .transparent()
                format.opaque = false
                let upright = rendering(format: format) { _, bounds in
                    draw(in: bounds)
                }
                guard let mask = upright.cgImage.flatMap({ Self.mask(of: $0, matching: range) }) else {
                    return nil
                }
                return upright.rendering(format: format) { context, bounds in
                    upright.draw(in: bounds)
                    // Core Graphics draws masks from the bottom up.
                    context.translateBy(x: 0, y: bounds.height)
                    context.scaleBy(x: 1, y: -1)
                    context.clip(to: bounds, mask: mask)
                    context.setBlendMode(.sourceIn)
                    context.setFillColor(color.cgColor)
                    context.fill(bounds)
                }
            }

            /// Returns a mask with the pixel size of `image`, white where its color is within `range` and black elsewhere.
            private static func mask(of image: CGImage, matching range: ColorRanges) -> CGImage? {
                let (width, height) = (image.width, image.height)
                guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                      let source = CGContext(
                          data: nil,
                          width: width,
                          height: height,
                          bitsPerComponent: 8,
                          bytesPerRow: width * 4,
                          space: space,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                      ),
                      let mask = CGContext(
                          data: nil,
                          width: width,
                          height: height,
                          bitsPerComponent: 8,
                          bytesPerRow: width,
                          space: CGColorSpaceCreateDeviceGray(),
                          bitmapInfo: CGImageAlphaInfo.none.rawValue
                      ),
                      let pixels = source.data?.assumingMemoryBound(to: UInt8.self),
                      let matches = mask.data?.assumingMemoryBound(to: UInt8.self) else {
                    return nil
                }
                source.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

                // The components are premultiplied, so each opacity has its own bounds.
                let red = (0 ... 255).map(range.red.premultiplied(by:))
                let green = (0 ... 255).map(range.green.premultiplied(by:))
                let blue = (0 ... 255).map(range.blue.premultiplied(by:))
                for index in 0 ..< width * height {
                    let pixel = pixels + index * 4
                    let alpha = Int(pixel[3])
                    let isMatch = red[alpha].contains(Int(pixel[0]))
                        && green[alpha].contains(Int(pixel[1]))
                        && blue[alpha].contains(Int(pixel[2]))
                    matches[index] = isMatch ? 255 : 0
                }
                return mask.makeImage()
            }
        }
    #endif

#endif
