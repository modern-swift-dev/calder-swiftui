#if canImport(Darwin)
    import CalderStdLib
    import Foundation

    #if canImport(UIKit)
        import UIKit

        /// Sugar syntax and utility methods for blending and adjusting `UIColor` instances.
        public extension UIColor {

            /// Returns a lighter/brighter version of the original color.
            ///
            /// If this color is dynamic, the result is dynamic too and follows the appearance. A pattern color is
            /// returned unchanged.
            /// - Parameter amount: The intensity of the blending, typically a value between 0.0 and 1.0.
            /// - Returns: The newly lightened color.
            func lighten(_ amount: CGFloat) -> UIColor {
                blend(with: .white, intensity: amount)
            }

            /// Returns a darker version of the original color.
            ///
            /// If this color is dynamic, the result is dynamic too and follows the appearance. A pattern color is
            /// returned unchanged.
            /// - Parameter amount: The intensity of the blending, typically a value between 0.0 and 1.0.
            /// - Returns: The newly darkened color.
            func darken(_ amount: CGFloat) -> UIColor {
                blend(with: .black, intensity: amount)
            }

            /// Blends the color with another specified color.
            ///
            /// If either color is dynamic, the result is dynamic too and follows the appearance. If either color is
            /// a pattern color, which has no components to blend, this color is returned unchanged.
            /// - Parameters:
            ///   - color: The `UIColor` to blend with.
            ///   - intensity: The intensity of the blending, where 0.0 means no blending (returns original color)
            ///                and 1.0 means full blending (returns `color`). Defaults to 0.0.
            /// - Returns: The newly blended color.
            func blend(with color: UIColor, intensity: CGFloat = 0.0) -> UIColor {
                UIColor.derived(from: self, color) {
                    // swiftlint:disable identifier_name
                    let range = (0.0 ... 1.0)
                    let intensity2 = range.clampedValue(intensity)
                    let intensity1 = 1.0 - intensity2

                    var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                    var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                    guard self.getRed(&r1, green: &g1, blue: &b1, alpha: &a1), color.getRed(&r2, green: &g2, blue: &b2, alpha: &a2) else {
                        return self
                    }

                    return UIColor(
                        red: range.clampedValue(intensity1 * r1 + intensity2 * r2),
                        green: range.clampedValue(intensity1 * g1 + intensity2 * g2),
                        blue: range.clampedValue(intensity1 * b1 + intensity2 * b2),
                        alpha: range.clampedValue(intensity1 * a1 + intensity2 * a2)
                    )
                    // swiftlint:enable identifier_name
                }
            }

            /// Returns a brighter version of the original color by increasing its brightness component.
            ///
            /// The alpha component is preserved. If this color is dynamic, the result is dynamic too and follows
            /// the appearance. A pattern color is returned unchanged.
            /// - Parameter amount: The amount by which to increase the brightness, typically a value between 0.0 and 1.0.
            /// - Returns: The newly brightened color.
            func brighten(_ amount: CGFloat) -> UIColor {
                UIColor.derived(from: self) {
                    var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                    guard self.getHue(&r1, saturation: &g1, brightness: &b1, alpha: &a1) else {
                        return self
                    }

                    return UIColor(
                        hue: r1,
                        saturation: g1,
                        brightness: b1 * (1.0 + amount),
                        alpha: a1
                    )
                }
            }

            /// Returns a dimmer version of the original color by decreasing its brightness component.
            ///
            /// The alpha component is preserved. If this color is dynamic, the result is dynamic too and follows
            /// the appearance. A pattern color is returned unchanged.
            /// - Parameter amount: The amount by which to decrease the brightness, typically a value between 0.0 and 1.0.
            /// - Returns: The newly dimmed color.
            func dim(_ amount: CGFloat) -> UIColor {
                UIColor.derived(from: self) {
                    var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
                    guard self.getHue(&r1, saturation: &g1, brightness: &b1, alpha: &a1) else {
                        return self
                    }

                    return UIColor(
                        hue: r1,
                        saturation: g1,
                        brightness: b1 * (1.0 - amount),
                        alpha: a1
                    )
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
