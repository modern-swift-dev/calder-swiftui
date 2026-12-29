#if canImport(Darwin)
    import CalderStdLib
    import Foundation

    #if canImport(UIKit)
        import UIKit

        /// Sugar syntax and utility methods for blending and adjusting `UIColor` instances.
        public extension UIColor {

            /// Returns a lighter version of the original color, blended towards white.
            ///
            /// The alpha component is preserved, and wide-gamut colors, such as Display P3 colors, stay in their gamut.
            /// If this color is dynamic, the result is dynamic too and follows the appearance. A pattern color is
            /// returned unchanged.
            /// - Parameter amount: How far to blend towards white, from 0.0 (unchanged) to 1.0 (white). Values outside
            ///   that range are clamped.
            /// - Returns: The newly lightened color.
            func lighten(_ amount: CGFloat) -> UIColor {
                mix(with: .white, intensity: amount, keepsAlpha: true)
            }

            /// Returns a darker version of the original color, blended towards black.
            ///
            /// The alpha component is preserved, and wide-gamut colors, such as Display P3 colors, stay in their gamut.
            /// If this color is dynamic, the result is dynamic too and follows the appearance. A pattern color is
            /// returned unchanged.
            /// - Parameter amount: How far to blend towards black, from 0.0 (unchanged) to 1.0 (black). Values outside
            ///   that range are clamped.
            /// - Returns: The newly darkened color.
            func darken(_ amount: CGFloat) -> UIColor {
                mix(with: .black, intensity: amount, keepsAlpha: true)
            }

            /// Blends the color with another specified color.
            ///
            /// The alpha components are blended too. Wide-gamut colors, such as Display P3 colors, aren't clipped to sRGB.
            /// If either color is dynamic, the result is dynamic too and follows the appearance. If either color is
            /// a pattern color, which has no components to blend, this color is returned unchanged.
            /// - Parameters:
            ///   - color: The `UIColor` to blend with.
            ///   - intensity: The intensity of the blending, where 0.0 means no blending (returns original color)
            ///                and 1.0 means full blending (returns `color`). Defaults to 0.0.
            /// - Returns: The newly blended color.
            func blend(with color: UIColor, intensity: CGFloat = 0.0) -> UIColor {
                mix(with: color, intensity: intensity, keepsAlpha: false)
            }

            /// Returns a brighter version of the original color by increasing its HSB brightness component.
            ///
            /// The hue, saturation, and alpha components are preserved. The brightness doesn't rise above 1.0, or above
            /// its original value for a wide-gamut color that is already brighter than that.
            /// If this color is dynamic, the result is dynamic too and follows the appearance. A pattern color is
            /// returned unchanged.
            /// - Parameter amount: The relative amount by which to increase the brightness, typically a value between 0.0
            ///   (unchanged) and 1.0 (doubled): the brightness is multiplied by `1 + amount`, so black stays black.
            /// - Returns: The newly brightened color.
            func brighten(_ amount: CGFloat) -> UIColor {
                scaleBrightness(by: 1.0 + amount)
            }

            /// Returns a dimmer version of the original color by decreasing its HSB brightness component.
            ///
            /// The hue, saturation, and alpha components are preserved. The brightness doesn't fall below 0.0.
            /// If this color is dynamic, the result is dynamic too and follows the appearance. A pattern color is
            /// returned unchanged.
            /// - Parameter amount: The relative amount by which to decrease the brightness, typically a value between 0.0
            ///   (unchanged) and 1.0 (black): the brightness is multiplied by `1 - amount`.
            /// - Returns: The newly dimmed color.
            func dim(_ amount: CGFloat) -> UIColor {
                scaleBrightness(by: 1.0 - amount)
            }

            private func mix(with color: UIColor, intensity: CGFloat, keepsAlpha: Bool) -> UIColor {
                // swiftlint:disable identifier_name
                let intensity2 = (0.0 ... 1.0).clampedValue(intensity)
                let intensity1 = 1.0 - intensity2
                guard intensity2 > 0 else {
                    return self
                }

                return UIColor.derived(from: self, color) {
                    var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                    var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                    guard self.getRed(&r1, green: &g1, blue: &b1, alpha: &a1), color.getRed(&r2, green: &g2, blue: &b2, alpha: &a2) else {
                        return self
                    }

                    return UIColor(
                        red: intensity1 * r1 + intensity2 * r2,
                        green: intensity1 * g1 + intensity2 * g2,
                        blue: intensity1 * b1 + intensity2 * b2,
                        alpha: keepsAlpha ? a1 : intensity1 * a1 + intensity2 * a2
                    )
                }
                // swiftlint:enable identifier_name
            }

            /// Multiplies the HSB brightness, which is the same as multiplying the red, green, and blue components.
            private func scaleBrightness(by factor: CGFloat) -> UIColor {
                guard factor != 1 else {
                    return self
                }

                return UIColor.derived(from: self) {
                    var (red, green, blue, alpha): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                    guard self.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
                        return self
                    }

                    let brightness = max(red, green, blue)
                    let maximumScale = brightness > 0 ? max(1, brightness) / brightness : 1
                    let scale = min(max(0, factor), maximumScale)
                    return UIColor(red: red * scale, green: green * scale, blue: blue * scale, alpha: alpha)
                }
            }

            /// Whether the color can have different components with different trait collections.
            ///
            /// This is always `false` on watchOS, which has no dynamic colors.
            package var isDynamic: Bool {
                #if os(watchOS)
                    false
                #else
                    // A fixed color resolves to itself, and a pattern color to a copy of itself.
                    resolvedColor(with: .current) !== self && cgColor.pattern == nil
                #endif
            }

            /// Returns the color `make` creates from `sources`, which it reads with the current trait collection.
            ///
            /// When a source is dynamic, the result is dynamic too and calls `make` for each trait collection it is
            /// resolved with.
            package static func derived(from sources: UIColor..., make: @escaping @Sendable () -> UIColor) -> UIColor {
                #if os(watchOS)
                    return make()
                #else
                    guard sources.contains(where: \.isDynamic) else {
                        return make()
                    }
                    return UIColor { traits in
                        var color = UIColor.clear
                        traits.performAsCurrent {
                            color = make()
                        }
                        return color
                    }
                #endif
            }
        }
    #endif

#endif
