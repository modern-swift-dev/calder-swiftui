#if canImport(AppKit) && !targetEnvironment(macCatalyst)
    import AppKit
    import CalderUIKit
    import Testing

    struct NSColorBlendTests {

        @Test func `brighten preserves alpha`() {
            let color = NSColor(srgbRed: 0.2, green: 0.4, blue: 0.6, alpha: 0.4)
            #expect(abs(color.brighten(0.2).alphaComponent - 0.4) < 0.01)
        }

        @Test func `dim preserves alpha`() {
            let color = NSColor(srgbRed: 0.2, green: 0.4, blue: 0.6, alpha: 0.4)
            #expect(abs(color.dim(0.2).alphaComponent - 0.4) < 0.01)
        }

        // MARK: - Opacity, gamut, and hue

        @Test func `darken and lighten keep the opacity`() {
            let red = NSColor(red: 1, green: 0, blue: 0, alpha: 0.5)
            #expect(Self.components(red.darken(0.5)) == [0.5, 0, 0, 0.5])
            #expect(Self.components(red.lighten(0.5)) == [1, 0.5, 0.5, 0.5])
            #expect(Self.components(NSColor.clear.darken(0.15))[3] == 0)
            #expect(Self.components(NSColor.clear.lighten(0.15))[3] == 0)
        }

        @Test func `an amount of zero returns the same color`() {
            let displayP3Red = NSColor(displayP3Red: 1, green: 0, blue: 0, alpha: 1)
            #expect(displayP3Red.darken(0) == displayP3Red)
            #expect(displayP3Red.lighten(0) == displayP3Red)
            #expect(displayP3Red.blend(with: .blue, intensity: 0) == displayP3Red)
            #expect(displayP3Red.brighten(0) == displayP3Red)
            #expect(displayP3Red.dim(0) == displayP3Red)
        }

        @Test func `display P3 colors stay in their gamut`() {
            // Display P3 red is (1.093, -0.227, -0.150) in extended sRGB.
            let displayP3Red = NSColor(displayP3Red: 1, green: 0, blue: 0, alpha: 1)
            #expect(Self.components(displayP3Red.darken(0.5)) == [0.547, -0.113, -0.075, 1])
            #expect(Self.components(displayP3Red.lighten(0.5)) == [1.047, 0.387, 0.425, 1])
            #expect(Self.components(displayP3Red.blend(with: NSColor(red: 0, green: 0, blue: 0, alpha: 1), intensity: 0.5)) == [0.547, -0.113, -0.075, 1])
            #expect(Self.components(displayP3Red.dim(0.5)) == [0.547, -0.113, -0.075, 1])
            #expect(Self.components(displayP3Red.brighten(0.5)) == [1.093, -0.227, -0.15, 1])
        }

        @Test func `brighten and dim keep the brightness between zero and one`() {
            let orange = NSColor(red: 0.8, green: 0.4, blue: 0, alpha: 1)
            #expect(Self.components(orange.brighten(0.5)) == [1, 0.5, 0, 1])
            #expect(Self.components(NSColor(red: 1, green: 1, blue: 1, alpha: 1).brighten(0.15)) == [1, 1, 1, 1])
            #expect(Self.components(orange.dim(1.5)) == [0, 0, 0, 1])
        }

        @Test func `brighten and dim scale the brightness`() {
            let color = NSColor(red: 0.4, green: 0.2, blue: 0, alpha: 1)
            #expect(Self.components(color.brighten(0.5)) == [0.6, 0.3, 0, 1])
            #expect(Self.components(color.dim(0.5)) == [0.2, 0.1, 0, 1])
            #expect(Self.components(NSColor(red: 0, green: 0, blue: 0, alpha: 1).brighten(0.5)) == [0, 0, 0, 1])
        }

        // MARK: - Dynamic colors

        @Test func `colors derived from a dynamic color follow the appearance`() throws {
            let base = Self.dynamicGray(light: 0.8, dark: 0.2)

            #expect(try Self.redLevels(base.darken(0.5)) == [0.4, 0.1])
            #expect(try Self.redLevels(base.lighten(0.5)) == [0.9, 0.6])
            #expect(try Self.redLevels(base.brighten(0.25)) == [1, 0.25])
            #expect(try Self.redLevels(base.dim(0.5)) == [0.4, 0.1])
        }

        @Test func `blending a fixed color with a dynamic color follows the appearance`() throws {
            let fixed = NSColor(srgbRed: 0.4, green: 0.4, blue: 0.4, alpha: 1)

            #expect(try Self.redLevels(fixed.blend(with: Self.dynamicGray(light: 0.8, dark: 0.2), intensity: 0.5)) == [0.6, 0.3])
        }

        @Test func `colors derived from a fixed color are equal`() {
            let fixed = NSColor(srgbRed: 0.2, green: 0.4, blue: 0.6, alpha: 1)
            #expect(fixed.darken(0.5) == fixed.darken(0.5))
            #expect(fixed.brighten(0.5) == fixed.brighten(0.5))
        }

        // MARK: - Pattern colors

        @Test func `blending returns a pattern color unchanged`() {
            let pattern = Self.pattern

            #expect(pattern.lighten(0.5) == pattern)
            #expect(pattern.darken(0.5) == pattern)
            #expect(pattern.blend(with: .red, intensity: 0.5) == pattern)
            #expect(pattern.brighten(0.5) == pattern)
            #expect(pattern.dim(0.5) == pattern)
        }

        @Test func `blending a color with a pattern color returns the color unchanged`() {
            let color = NSColor(srgbRed: 0.2, green: 0.4, blue: 0.6, alpha: 1)
            #expect(color.blend(with: Self.pattern, intensity: 0.5) == color)
        }

        @Test func `a dynamic color that resolves to a pattern color can be blended`() {
            let pattern = Self.pattern
            let blended = NSColor(name: nil) { _ in pattern }.darken(0.5)
            #expect(blended.usingType(.pattern) == pattern)
        }

        private static let pattern = NSColor(patternImage: NSImage(size: NSSize(width: 4, height: 4), flipped: false) { rect in
            NSColor.red.setFill()
            rect.fill()
            return true
        })

        /// The extended sRGB components and alpha of `color`, rounded to three decimals.
        private static func components(_ color: NSColor) -> [CGFloat] {
            guard let color = color.usingColorSpace(.extendedSRGB) else {
                return []
            }
            return [color.redComponent, color.greenComponent, color.blueComponent, color.alphaComponent].map { ($0 * 1000).rounded() / 1000 }
        }

        private static func dynamicGray(light: CGFloat, dark: CGFloat) -> NSColor {
            NSColor(name: nil) { appearance in
                let level = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
                return NSColor(srgbRed: level, green: level, blue: level, alpha: 1)
            }
        }

        /// The red component of `color` in the light and dark appearances, rounded to three decimals.
        private static func redLevels(_ color: NSColor) throws -> [CGFloat] {
            try [NSAppearance.Name.aqua, .darkAqua].map { name in
                let appearance = try #require(NSAppearance(named: name))
                var level: CGFloat?
                appearance.performAsCurrentDrawingAppearance {
                    level = color.usingColorSpace(.extendedSRGB)?.redComponent
                }
                return try (#require(level) * 1000).rounded() / 1000
            }
        }
    }
#endif
