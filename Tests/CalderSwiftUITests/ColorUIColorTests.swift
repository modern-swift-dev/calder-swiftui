#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if canImport(UIKit)
        @testable import CalderSwiftUI
        @testable import CalderUIKit
        import Foundation
        import SwiftUI
        import Testing
        import UIKit

        struct ColorUIColorTests {

            // MARK: - Helper to extract RGB components

            private func getRGBComponents(_ color: Color) -> (red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
                let uiColor = UIColor(color)
                var r: CGFloat = 0
                var g: CGFloat = 0
                var b: CGFloat = 0
                var a: CGFloat = 0
                uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                return (r, g, b, a)
            }

            // MARK: - UIColor textColor

            @Test func `ui color text color for white`() {
                let color = UIColor.white
                let textColor = color.contrastingTextColor()
                // White background should return dark text
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                textColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                #expect(r == 0 && g == 0 && b == 0) // Black
            }

            @Test func `ui color text color for black`() {
                let color = UIColor.black
                let textColor = color.contrastingTextColor()
                // Black background should return light text
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                textColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                #expect(r == 1 && g == 1 && b == 1) // White
            }

            @available(*, deprecated)
            @Test func `deprecated ui color textColor forwards to contrastingTextColor`() {
                let color = UIColor.black
                #expect(color.textColor == color.contrastingTextColor())
            }

            @Test func `ui color contrasting text color custom colors`() {
                let color = UIColor.red
                let textColor = color.contrastingTextColor(light: .yellow, dark: .blue)
                // Yellow has a contrast ratio of 3.72 against red and blue only 2.15, so yellow wins
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                textColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                #expect(r == 1 && g == 1 && b == 0) // Yellow
            }

            @Test func `ui color contrast ratio matches WCAG references`() {
                #expect(abs(UIColor.black.contrastRatio(with: .white) - 21) < 0.005)
                #expect(abs(UIColor.white.contrastRatio(with: .black) - 21) < 0.005)
                #expect(abs(UIColor.red.contrastRatio(with: .red) - 1) < 0.005)
                #expect(abs(UIColor(red: 0x76 / 255, green: 0x76 / 255, blue: 0x76 / 255, alpha: 1).contrastRatio(with: .white) - 4.54) < 0.005)
            }

            @Test func `ui color contrasting text color picks higher contrast candidate`() {
                // Pure red has luma below 0.5 but a higher contrast ratio against black (5.25) than white (4.00).
                #expect(UIColor.red.contrastingTextColor() == .black)
                #expect(UIColor.blue.contrastingTextColor() == .white)
            }

            // MARK: - UIColor asSwiftUIColor

            @Test func `ui color as swift UI color`() {
                let uiColor = UIColor.red
                let swiftUIColor = uiColor.asSwiftUIColor
                let components = getRGBComponents(swiftUIColor)
                #expect(components.red == 1)
                #expect(components.green == 0)
                #expect(components.blue == 0)
            }

            // MARK: - Color rgb property

            @Test func `color RGB property for red`() {
                let color = Color.red
                let rgb = color.rgb
                #expect(rgb.hasPrefix("#"))
                #expect(rgb.count == 7)
            }

            @Test func `color RGB property for black`() {
                let color = Color(red: 0, green: 0, blue: 0)
                let rgb = color.rgb
                #expect(rgb == "#000000")
            }

            @Test func `color RGB property for white`() {
                let color = Color(red: 1, green: 1, blue: 1)
                let rgb = color.rgb
                #expect(rgb == "#FFFFFF")
            }

            // MARK: - Color rgba property

            @Test func `color RGBA property for red`() {
                let color = Color.red
                let rgba = color.rgba
                #expect(rgba.hasPrefix("#"))
                #expect(rgba.count == 9)
            }

            @Test func `color RGBA property for black opaque`() {
                let color = Color(red: 0, green: 0, blue: 0).opacity(1)
                let rgba = color.rgba
                #expect(rgba == "#000000FF")
            }

            @Test func `color RGB property clamps display P3 colors to sRGB`() {
                #expect(Color(.displayP3, red: 0, green: 1, blue: 0).rgb == "#00FF00")
                #expect(Color(.displayP3, red: 1, green: 0, blue: 0).rgba == "#FF0000FF")
            }

            // MARK: - Color textColor

            @Test func `color text color for white`() {
                let color = Color.white
                let textColor = color.textColor
                let components = getRGBComponents(textColor)
                // White should return black text
                #expect(components.red == 0)
                #expect(components.green == 0)
                #expect(components.blue == 0)
            }

            @Test func `color text color for black`() {
                let color = Color.black
                let textColor = color.textColor
                let components = getRGBComponents(textColor)
                // Black should return white text
                #expect(components.red == 1)
                #expect(components.green == 1)
                #expect(components.blue == 1)
            }

            // MARK: - Color darken

            @Test func `color darken`() {
                let color = Color.white
                let darkened = color.darken()
                let components = getRGBComponents(darkened)
                // Darkened white should be less than 1
                #expect(components.red < 1)
                #expect(components.green < 1)
                #expect(components.blue < 1)
            }

            @Test func `color darken with amount`() {
                let color = Color.white
                let darkened = color.darken(amount: 0.5)
                let components = getRGBComponents(darkened)
                #expect(components.red < 0.6)
                #expect(components.green < 0.6)
                #expect(components.blue < 0.6)
            }

            // MARK: - Color lighten

            @Test func `color lighten`() {
                let color = Color.black
                let lightened = color.lighten()
                let components = getRGBComponents(lightened)
                // Lightened black should be greater than 0
                #expect(components.red > 0)
                #expect(components.green > 0)
                #expect(components.blue > 0)
            }

            @Test func `color lighten with amount`() {
                let color = Color.black
                let lightened = color.lighten(amount: 0.5)
                let components = getRGBComponents(lightened)
                #expect(components.red > 0.4)
                #expect(components.green > 0.4)
                #expect(components.blue > 0.4)
            }

            // MARK: - Color brighten

            @Test func `color brighten`() {
                let color = Color(red: 0.5, green: 0.5, blue: 0.5)
                let brightened = color.brighten()
                let components = getRGBComponents(brightened)
                #expect(components.red > 0.5)
                #expect(components.green > 0.5)
                #expect(components.blue > 0.5)
            }

            @Test func `color brighten with amount`() {
                let color = Color(red: 0.5, green: 0.5, blue: 0.5)
                let brightened = color.brighten(amount: 0.3)
                let components = getRGBComponents(brightened)
                #expect(components.red > 0.6)
                #expect(components.green > 0.6)
                #expect(components.blue > 0.6)
            }

            // MARK: - Color dim

            @Test func `color dim`() {
                let color = Color(red: 0.5, green: 0.5, blue: 0.5)
                let dimmed = color.dim()
                let components = getRGBComponents(dimmed)
                #expect(components.red < 0.5)
                #expect(components.green < 0.5)
                #expect(components.blue < 0.5)
            }

            @Test func `color dim with amount`() {
                let color = Color(red: 0.5, green: 0.5, blue: 0.5)
                let dimmed = color.dim(amount: 0.3)
                let components = getRGBComponents(dimmed)
                #expect(components.red < 0.4)
                #expect(components.green < 0.4)
                #expect(components.blue < 0.4)
            }

            // MARK: - Color contrastingTextColor

            // MARK: - Opacity, gamut, and hue

            @Test func `clear color stays clear when darkened or lightened`() {
                #expect(getRGBComponents(Color.clear.darken()).alpha == 0)
                #expect(getRGBComponents(Color.clear.lighten()).alpha == 0)
            }

            @Test func `derived display P3 colors keep their gamut`() {
                let red = Color(.displayP3, red: 1, green: 0, blue: 0)
                for unchanged in [red.darken(amount: 0), red.lighten(amount: 0), red.brighten(amount: 0), red.dim(amount: 0)] {
                    // Display P3 red is brighter than sRGB red, whose linear red is 1.
                    #expect(unchanged.resolve(in: EnvironmentValues()).linearRed > 1.2)
                }
                #expect(red.darken(amount: 0.01).resolve(in: EnvironmentValues()).linearRed > 1.1)
            }

            @Test func `brighten keeps the hue of a bright color`() {
                #expect(Color(red: 1, green: 0.5, blue: 0).brighten(amount: 0.5).rgb == "#FF8000")
            }

            // MARK: - Pattern colors

            @Test func `contrast helpers treat a pattern color as black`() {
                let pattern = UIColor(patternImage: UIColor.red.asSquare(4))

                #expect(pattern.contrastingTextColor() == .white)
                #expect(abs(pattern.contrastRatio(with: .white) - 21) < 0.005)
                #expect(Color(uiColor: pattern).textColor == .white)
                #expect(Color(uiColor: pattern).contrastingTextColor() == .white)
            }

            @Test func `color helpers accept a pattern color`() {
                let pattern = UIColor(patternImage: UIColor.red.asSquare(4))
                let color = Color(uiColor: pattern)

                #expect(color.rgb == "#000000")
                #expect(color.rgba == "#000000FF")
                #expect(UIColor(color.darken()) == pattern)
                #expect(UIColor(color.lighten()) == pattern)
                #expect(UIColor(color.brighten()) == pattern)
                #expect(UIColor(color.dim()) == pattern)
            }

            // MARK: - Color uiColor property

            @Test func `color UI color property`() {
                // Use explicit RGB color instead of Color.red (which is a system color with non-standard RGB values)
                let swiftUIColor = Color(red: 1, green: 0, blue: 0)
                let uiColor = swiftUIColor.uiColor
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                #expect(r == 1)
                #expect(g == 0)
                #expect(b == 0)
            }

            @Test func `color UI color property for custom color`() {
                let swiftUIColor = Color(red: 0.5, green: 0.3, blue: 0.7)
                let uiColor = swiftUIColor.uiColor
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                #expect(abs(r - 0.5) < 0.01)
                #expect(abs(g - 0.3) < 0.01)
                #expect(abs(b - 0.7) < 0.01)
            }
        }
    #endif

#endif
