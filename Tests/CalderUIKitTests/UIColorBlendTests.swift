#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if canImport(UIKit)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit

        struct UIColorBlendTests {

            /// Helper to compare color components with tolerance
            private func getComponents(_ color: UIColor) -> (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                color.getRed(&r, green: &g, blue: &b, alpha: &a)
                return (r, g, b, a)
            }

            /// The extended sRGB components and alpha of `color`, rounded to three decimals.
            private func roundedComponents(_ color: UIColor) -> [CGFloat] {
                let (r, g, b, a) = getComponents(color)
                return [r, g, b, a].map { ($0 * 1000).rounded() / 1000 }
            }

            private func isApproximatelyEqual(_ a: CGFloat, _ b: CGFloat, tolerance: CGFloat = 0.01) -> Bool {
                abs(a - b) < tolerance
            }

            // MARK: - lighten Tests

            @Test func `lighten zero amount returns original color`() {
                let color = UIColor.red
                let lightened = color.lighten(0.0)
                let original = getComponents(color)
                let result = getComponents(lightened)
                #expect(isApproximatelyEqual(original.r, result.r))
                #expect(isApproximatelyEqual(original.g, result.g))
                #expect(isApproximatelyEqual(original.b, result.b))
            }

            @Test func `lighten full amount returns white`() {
                let color = UIColor.black
                let lightened = color.lighten(1.0)
                let result = getComponents(lightened)
                #expect(isApproximatelyEqual(result.r, 1.0))
                #expect(isApproximatelyEqual(result.g, 1.0))
                #expect(isApproximatelyEqual(result.b, 1.0))
            }

            @Test func `lighten half amount`() {
                let color = UIColor.black
                let lightened = color.lighten(0.5)
                let result = getComponents(lightened)
                #expect(isApproximatelyEqual(result.r, 0.5))
                #expect(isApproximatelyEqual(result.g, 0.5))
                #expect(isApproximatelyEqual(result.b, 0.5))
            }

            @Test func `lighten red`() {
                let color = UIColor.red
                let lightened = color.lighten(0.5)
                let result = getComponents(lightened)
                #expect(result.r >= 0.5)
                #expect(result.g >= 0.0)
                #expect(result.b >= 0.0)
            }

            // MARK: - darken Tests

            @Test func `darken zero amount returns original color`() {
                let color = UIColor.white
                let darkened = color.darken(0.0)
                let original = getComponents(color)
                let result = getComponents(darkened)
                #expect(isApproximatelyEqual(original.r, result.r))
                #expect(isApproximatelyEqual(original.g, result.g))
                #expect(isApproximatelyEqual(original.b, result.b))
            }

            @Test func `darken full amount returns black`() {
                let color = UIColor.white
                let darkened = color.darken(1.0)
                let result = getComponents(darkened)
                #expect(isApproximatelyEqual(result.r, 0.0))
                #expect(isApproximatelyEqual(result.g, 0.0))
                #expect(isApproximatelyEqual(result.b, 0.0))
            }

            @Test func `darken half amount`() {
                let color = UIColor.white
                let darkened = color.darken(0.5)
                let result = getComponents(darkened)
                #expect(isApproximatelyEqual(result.r, 0.5))
                #expect(isApproximatelyEqual(result.g, 0.5))
                #expect(isApproximatelyEqual(result.b, 0.5))
            }

            // MARK: - blend Tests

            @Test func `blend zero intensity returns original color`() {
                let color1 = UIColor.red
                let color2 = UIColor.blue
                let blended = color1.blend(with: color2, intensity: 0.0)
                let original = getComponents(color1)
                let result = getComponents(blended)
                #expect(isApproximatelyEqual(original.r, result.r))
                #expect(isApproximatelyEqual(original.g, result.g))
                #expect(isApproximatelyEqual(original.b, result.b))
            }

            @Test func `blend full intensity returns second color`() {
                let color1 = UIColor.red
                let color2 = UIColor.blue
                let blended = color1.blend(with: color2, intensity: 1.0)
                let target = getComponents(color2)
                let result = getComponents(blended)
                #expect(isApproximatelyEqual(target.r, result.r))
                #expect(isApproximatelyEqual(target.g, result.g))
                #expect(isApproximatelyEqual(target.b, result.b))
            }

            @Test func `blend half intensity returns midpoint`() {
                let color1 = UIColor.black
                let color2 = UIColor.white
                let blended = color1.blend(with: color2, intensity: 0.5)
                let result = getComponents(blended)
                #expect(isApproximatelyEqual(result.r, 0.5))
                #expect(isApproximatelyEqual(result.g, 0.5))
                #expect(isApproximatelyEqual(result.b, 0.5))
            }

            @Test func `blend red and blue`() {
                let red = UIColor.red
                let blue = UIColor.blue
                let blended = red.blend(with: blue, intensity: 0.5)
                let result = getComponents(blended)
                #expect(isApproximatelyEqual(result.r, 0.5))
                #expect(isApproximatelyEqual(result.g, 0.0))
                #expect(isApproximatelyEqual(result.b, 0.5))
            }

            @Test func `blend clamps intensity above one`() {
                let color1 = UIColor.red
                let color2 = UIColor.blue
                let blended = color1.blend(with: color2, intensity: 1.5)
                let target = getComponents(color2)
                let result = getComponents(blended)
                #expect(isApproximatelyEqual(target.r, result.r))
                #expect(isApproximatelyEqual(target.g, result.g))
                #expect(isApproximatelyEqual(target.b, result.b))
            }

            @Test func `blend clamps intensity below zero`() {
                let color1 = UIColor.red
                let color2 = UIColor.blue
                let blended = color1.blend(with: color2, intensity: -0.5)
                let original = getComponents(color1)
                let result = getComponents(blended)
                #expect(isApproximatelyEqual(original.r, result.r))
                #expect(isApproximatelyEqual(original.g, result.g))
                #expect(isApproximatelyEqual(original.b, result.b))
            }

            @Test func `blend preserves alpha`() {
                let color1 = UIColor.red.withAlphaComponent(0.8)
                let color2 = UIColor.blue.withAlphaComponent(0.4)
                let blended = color1.blend(with: color2, intensity: 0.5)
                let result = getComponents(blended)
                #expect(isApproximatelyEqual(result.a, 0.6))
            }

            // MARK: - brighten Tests

            @Test func `brighten increase brightness`() {
                let color = UIColor(hue: 0.5, saturation: 0.5, brightness: 0.5, alpha: 1.0)
                let brightened = color.brighten(0.2)
                var originalBrightness: CGFloat = 0
                var resultBrightness: CGFloat = 0
                color.getHue(nil, saturation: nil, brightness: &originalBrightness, alpha: nil)
                brightened.getHue(nil, saturation: nil, brightness: &resultBrightness, alpha: nil)
                #expect(resultBrightness > originalBrightness)
            }

            @Test func `brighten zero amount same color`() {
                let color = UIColor(hue: 0.5, saturation: 0.5, brightness: 0.5, alpha: 1.0)
                let brightened = color.brighten(0.0)
                var originalBrightness: CGFloat = 0
                var resultBrightness: CGFloat = 0
                color.getHue(nil, saturation: nil, brightness: &originalBrightness, alpha: nil)
                brightened.getHue(nil, saturation: nil, brightness: &resultBrightness, alpha: nil)
                #expect(isApproximatelyEqual(resultBrightness, originalBrightness))
            }

            @Test func `brighten preserves alpha`() {
                let color = UIColor(hue: 0.5, saturation: 0.5, brightness: 0.5, alpha: 0.4)
                #expect(isApproximatelyEqual(getComponents(color.brighten(0.2)).a, 0.4))
            }

            // MARK: - dim Tests

            @Test func `dim decreases brightness`() {
                let color = UIColor(hue: 0.5, saturation: 0.5, brightness: 0.8, alpha: 1.0)
                let dimmed = color.dim(0.2)
                var originalBrightness: CGFloat = 0
                var resultBrightness: CGFloat = 0
                color.getHue(nil, saturation: nil, brightness: &originalBrightness, alpha: nil)
                dimmed.getHue(nil, saturation: nil, brightness: &resultBrightness, alpha: nil)
                #expect(resultBrightness < originalBrightness)
            }

            @Test func `dim zero amount same color`() {
                let color = UIColor(hue: 0.5, saturation: 0.5, brightness: 0.5, alpha: 1.0)
                let dimmed = color.dim(0.0)
                var originalBrightness: CGFloat = 0
                var resultBrightness: CGFloat = 0
                color.getHue(nil, saturation: nil, brightness: &originalBrightness, alpha: nil)
                dimmed.getHue(nil, saturation: nil, brightness: &resultBrightness, alpha: nil)
                #expect(isApproximatelyEqual(resultBrightness, originalBrightness))
            }

            @Test func `dim preserves alpha`() {
                let color = UIColor(hue: 0.5, saturation: 0.5, brightness: 0.5, alpha: 0.4)
                #expect(isApproximatelyEqual(getComponents(color.dim(0.2)).a, 0.4))
            }

            @Test func `dim full amount returns black`() {
                let color = UIColor(hue: 0.5, saturation: 0.5, brightness: 0.5, alpha: 1.0)
                let dimmed = color.dim(1.0)
                var resultBrightness: CGFloat = 0
                dimmed.getHue(nil, saturation: nil, brightness: &resultBrightness, alpha: nil)
                #expect(isApproximatelyEqual(resultBrightness, 0.0))
            }

            // MARK: - Opacity, gamut, and hue

            @Test func `darken and lighten keep the opacity`() {
                let red = UIColor(red: 1, green: 0, blue: 0, alpha: 0.5)
                #expect(roundedComponents(red.darken(0.5)) == [0.5, 0, 0, 0.5])
                #expect(roundedComponents(red.lighten(0.5)) == [1, 0.5, 0.5, 0.5])
                #expect(roundedComponents(UIColor.clear.darken(0.15))[3] == 0)
                #expect(roundedComponents(UIColor.clear.lighten(0.15))[3] == 0)
            }

            @Test func `an amount of zero returns the same color`() {
                let displayP3Red = UIColor(displayP3Red: 1, green: 0, blue: 0, alpha: 1)
                #expect(displayP3Red.darken(0) == displayP3Red)
                #expect(displayP3Red.lighten(0) == displayP3Red)
                #expect(displayP3Red.blend(with: .blue, intensity: 0) == displayP3Red)
                #expect(displayP3Red.brighten(0) == displayP3Red)
                #expect(displayP3Red.dim(0) == displayP3Red)
            }

            @Test func `display P3 colors stay in their gamut`() {
                // Display P3 red is (1.093, -0.227, -0.150) in extended sRGB.
                let displayP3Red = UIColor(displayP3Red: 1, green: 0, blue: 0, alpha: 1)
                #expect(roundedComponents(displayP3Red.darken(0.5)) == [0.547, -0.113, -0.075, 1])
                #expect(roundedComponents(displayP3Red.lighten(0.5)) == [1.047, 0.387, 0.425, 1])
                #expect(roundedComponents(displayP3Red.blend(with: UIColor(red: 0, green: 0, blue: 0, alpha: 1), intensity: 0.5)) == [0.547, -0.113, -0.075, 1])
                #expect(roundedComponents(displayP3Red.dim(0.5)) == [0.547, -0.113, -0.075, 1])
                #expect(roundedComponents(displayP3Red.brighten(0.5)) == [1.093, -0.227, -0.15, 1])
            }

            @Test func `brighten and dim keep the brightness between zero and one`() {
                let orange = UIColor(red: 0.8, green: 0.4, blue: 0, alpha: 1)
                #expect(roundedComponents(orange.brighten(0.5)) == [1, 0.5, 0, 1])
                #expect(roundedComponents(UIColor(red: 1, green: 1, blue: 1, alpha: 1).brighten(0.15)) == [1, 1, 1, 1])
                #expect(roundedComponents(orange.dim(1.5)) == [0, 0, 0, 1])
            }

            @Test func `brighten and dim scale the brightness`() {
                let color = UIColor(red: 0.4, green: 0.2, blue: 0, alpha: 1)
                #expect(roundedComponents(color.brighten(0.5)) == [0.6, 0.3, 0, 1])
                #expect(roundedComponents(color.dim(0.5)) == [0.2, 0.1, 0, 1])
                #expect(roundedComponents(UIColor(red: 0, green: 0, blue: 0, alpha: 1).brighten(0.5)) == [0, 0, 0, 1])
            }

            // MARK: - Pattern colors

            @Test func `blending returns a pattern color unchanged`() {
                let pattern = UIColor(patternImage: UIColor.red.asSquare(4))

                #expect(pattern.lighten(0.5) == pattern)
                #expect(pattern.darken(0.5) == pattern)
                #expect(pattern.blend(with: .red, intensity: 0.5) == pattern)
                #expect(pattern.brighten(0.5) == pattern)
                #expect(pattern.dim(0.5) == pattern)
            }

            @Test func `blending a color with a pattern color returns the color unchanged`() {
                let color = UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1)
                #expect(color.blend(with: UIColor(patternImage: UIColor.red.asSquare(4)), intensity: 0.5) == color)
            }

            // MARK: - Dynamic colors

            #if !os(watchOS)
                @Test func `colors derived from a dynamic color follow the appearance`() {
                    let base = Self.dynamicGray(light: 0.8, dark: 0.2)

                    #expect(redLevels(base.darken(0.5)) == [0.4, 0.1])
                    #expect(redLevels(base.lighten(0.5)) == [0.9, 0.6])
                    #expect(redLevels(base.brighten(0.25)) == [1, 0.25])
                    #expect(redLevels(base.dim(0.5)) == [0.4, 0.1])
                }

                @Test func `blending a fixed color with a dynamic color follows the appearance`() {
                    let fixed = UIColor(red: 0.4, green: 0.4, blue: 0.4, alpha: 1)

                    #expect(redLevels(fixed.blend(with: Self.dynamicGray(light: 0.8, dark: 0.2), intensity: 0.5)) == [0.6, 0.3])
                }

                private static func dynamicGray(light: CGFloat, dark: CGFloat) -> UIColor {
                    UIColor { traits in
                        let level = traits.userInterfaceStyle == .dark ? dark : light
                        return UIColor(red: level, green: level, blue: level, alpha: 1)
                    }
                }

                /// The red component of `color` in the light and dark appearances, rounded to three decimals.
                private func redLevels(_ color: UIColor) -> [CGFloat] {
                    [UIUserInterfaceStyle.light, .dark].map { style in
                        let resolved = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
                        return (getComponents(resolved).r * 1000).rounded() / 1000
                    }
                }
            #endif

            @Test func `colors derived from a fixed color are equal`() {
                let fixed = UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1)
                #expect(fixed.darken(0.5) == fixed.darken(0.5))
                #expect(fixed.brighten(0.5) == fixed.brighten(0.5))
            }
        }
    #endif

#endif
