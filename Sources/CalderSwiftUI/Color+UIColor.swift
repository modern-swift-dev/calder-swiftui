#if canImport(SwiftUI)
    import CalderUIKit
    import Foundation
    import SwiftUI

    #if canImport(UIKit)
        import UIKit

        public extension UIColor {

            /// A contrasting color for text layered on top of this color: black or white.
            ///
            /// Deprecated for consistency with `NSColor`, whose `textColor` instance property collides with
            /// AppKit's `NSColor.textColor` system color.
            @available(*, deprecated, renamed: "contrastingTextColor()")
            var textColor: UIColor {
                contrastingTextColor()
            }

            /// A contrasting UIColor for text layered on top of the current UIColor instance.
            ///
            /// Returns whichever of `light` and `dark` has the higher WCAG 2.x contrast ratio against this
            /// color (see ``contrastRatio(with:)``); `dark` wins a tie. Dynamic colors are resolved with the
            /// current trait collection and alpha is ignored. A pattern color counts as black.
            /// - Parameters:
            ///   - light: The candidate for dark backgrounds. Defaults to white.
            ///   - dark: The candidate for light backgrounds. Defaults to black.
            /// - Returns: `light` or `dark`.
            func contrastingTextColor(light: UIColor = .white, dark: UIColor = .black) -> UIColor {
                contrastRatio(with: light) > contrastRatio(with: dark) ? light : dark
            }

            /// The WCAG 2.x contrast ratio between this color and another, from `1` to `21`.
            ///
            /// Colors are converted to sRGB (dynamic colors are resolved with the current trait collection)
            /// and alpha is ignored. A pattern color counts as black. The ratio is symmetric.
            /// - Parameter other: The color to compare with.
            /// - Returns: The contrast ratio, between `1` and `21`.
            func contrastRatio(with other: UIColor) -> Double {
                WCAGContrast.ratio(relativeLuminance, other.relativeLuminance)
            }

            private var relativeLuminance: Double {
                var r: CGFloat = 0
                var g: CGFloat = 0
                var b: CGFloat = 0
                var a: CGFloat = 0
                getRed(&r, green: &g, blue: &b, alpha: &a)
                return WCAGContrast.relativeLuminance(red: Double(r), green: Double(g), blue: Double(b))
            }

            /// This color as a SwiftUI `Color`.
            var asSwiftUIColor: Color {
                Color(uiColor: self)
            }
        }

        public extension Color {

            /// The color as a `#`-prefixed hexadecimal RGB string, such as `#AABBCC`.
            ///
            /// See `UIColor.toRGB(_:)` in CalderUIKit for how channels are converted.
            var rgb: String {
                UIColor(self).toRGB("#")
            }

            /// The color as a `#`-prefixed hexadecimal RGBA string, such as `#AABBCCDD`.
            ///
            /// See `UIColor.toRGBA(_:)` in CalderUIKit for how channels are converted.
            var rgba: String {
                UIColor(self).toRGBA("#")
            }

            /// A legible color for text on top of this color: black or white, whichever has the higher WCAG 2.x
            /// contrast ratio.
            ///
            /// If this color is dynamic, the text color is dynamic too: it follows the appearance and the color
            /// scheme of the view that uses it. A pattern color counts as black. To choose the candidates or the environment, use
            /// ``contrastingTextColor(light:dark:in:)``.
            var textColor: Color {
                let background = UIColor(self)
                guard background.isDynamic else {
                    return higherContrast(light: .white, dark: .black, in: EnvironmentValues())
                }
                return UIColor.derived(from: background) { background.contrastingTextColor() }.asSwiftUIColor
            }

            /// Returns a darker version of this color, blended towards black.
            ///
            /// If this color is dynamic, the result is dynamic too: it follows the appearance and the color scheme of
            /// the view that uses it. Alpha is preserved. A pattern color is returned unchanged.
            /// - Parameter amount: How far to blend towards black, from `0` (unchanged) to `1` (black). Values
            ///   outside that range are clamped. Defaults to `0.15`.
            /// - Returns: The darkened color.
            func darken(amount: CGFloat = 0.15) -> Color {
                UIColor(self).darken(amount).asSwiftUIColor
            }

            /// Returns a lighter version of this color, blended towards white.
            ///
            /// If this color is dynamic, the result is dynamic too: it follows the appearance and the color scheme of
            /// the view that uses it. Alpha is preserved. A pattern color is returned unchanged.
            /// - Parameter amount: How far to blend towards white, from `0` (unchanged) to `1` (white). Values
            ///   outside that range are clamped. Defaults to `0.15`.
            /// - Returns: The lightened color.
            func lighten(amount: CGFloat = 0.15) -> Color {
                UIColor(self).lighten(amount).asSwiftUIColor
            }

            /// Returns a brighter version of this color by increasing its HSB brightness.
            ///
            /// Hue and saturation stay the same and alpha is preserved. Unlike ``lighten(amount:)``, this doesn't
            /// blend towards white. If this color is dynamic, the result is dynamic too.
            /// A pattern color is returned unchanged.
            /// - Parameter amount: The relative increase of the brightness, typically from `0` (unchanged) to `1` (doubled). The
            ///   brightness is multiplied by `1 + amount` and doesn't rise above its maximum, and black stays black.
            ///   Defaults to `0.15`.
            /// - Returns: The brightened color.
            func brighten(amount: CGFloat = 0.15) -> Color {
                UIColor(self).brighten(amount).asSwiftUIColor
            }

            /// Returns a dimmer version of this color by decreasing its HSB brightness.
            ///
            /// Hue and saturation stay the same and alpha is preserved. Unlike ``darken(amount:)``, this doesn't
            /// blend towards black. If this color is dynamic, the result is dynamic too.
            /// A pattern color is returned unchanged.
            /// - Parameter amount: The relative decrease of the brightness, typically from `0` (unchanged) to `1` (black). The
            ///   brightness is multiplied by `1 - amount` and doesn't fall below `0`. Defaults to `0.15`.
            /// - Returns: The dimmed color.
            func dim(amount: CGFloat = 0.15) -> Color {
                UIColor(self).dim(amount).asSwiftUIColor
            }

            /// Return the UIColor for this SwiftUI Color
            var uiColor: UIColor {
                UIColor(self)
            }
        }

    #endif

#endif
