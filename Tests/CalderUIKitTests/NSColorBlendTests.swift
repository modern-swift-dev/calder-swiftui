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
