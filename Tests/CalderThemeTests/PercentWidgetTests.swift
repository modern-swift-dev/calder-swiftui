#if canImport(SwiftUI)
    @testable import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct PercentWidgetTests {
        private static let english = Locale(identifier: "en_US")
        private static let french = Locale(identifier: "fr_FR")

        @Test(arguments: [(-0.5, 0.0), (0.0, 0.0), (0.25, 0.25), (1.0, 1.0), (1.5, 1.0), (50.0, 1.0)])
        func `percent view clamps its value to the documented 0 to 1 range`(value: Double, expected: Double) {
            #expect(PercentView(value: value).clampedValue == expected)
        }

        @Test(arguments: [
            (UInt(25), UInt(2), "1,250%"),
            (UInt(100_000), UInt(1), "10,000,000%"),
            (UInt(3), UInt(2), "150%"),
            (UInt(1), UInt(3), "33.33%"),
            (UInt(0), UInt(5), "0%")
        ])
        func `percent bar shows every digit of its percentage`(value: UInt, total: UInt, expected: String) {
            #expect(PercentBar(value: value, total: total).percentText(locale: Self.english) == expected)
        }

        @Test func `percent bar has no percentage for a zero total or when hidden`() {
            #expect(PercentBar(value: 3, total: 0).percentText(locale: Self.english) == nil)
            #expect(PercentBar(value: 3, total: 4, percent: false).percentText(locale: Self.english) == nil)
        }

        @Test func `percent view exposes a localised percentage`() {
            #expect(PercentView(value: 0.25).accessibilityPercent(locale: Self.english) == "25%")
            #expect(PercentView(value: 3).accessibilityPercent(locale: Self.english) == "100%")
            #expect(PercentView(value: 0.25).accessibilityPercent(locale: Self.french) == "25\u{00A0}%")
        }

        @Test func `percentage circle exposes zero as a percentage instead of a dash`() {
            #expect(PercentageCircle(percent: 0).accessibilityPercent(locale: Self.english) == "0%")
            #expect(PercentageCircle(percent: -0.3).accessibilityPercent(locale: Self.english) == "0%")
            #expect(PercentageCircle(percent: 0.25).accessibilityPercent(locale: Self.french) == "25\u{00A0}%")
        }

        @Test(arguments: [(1.0 / 3, "33.33%"), (0.5, "50%"), (0.99999999, "100%")])
        func `percentages have at most two fraction digits`(value: Double, expected: String) {
            #expect(PercentageCircle(percent: value).displayText(locale: Self.english) == expected)
            #expect(PercentageCircle(percent: value).accessibilityPercent(locale: Self.english) == expected)
            #expect(PercentView(value: value).accessibilityPercent(locale: Self.english) == expected)
        }

        @Test(arguments: [Double.nan, .infinity, -.infinity])
        func `a percentage that is not finite is shown and announced as zero`(value: Double) throws {
            #expect(PercentageCircle(percent: value).text == "-")
            #expect(PercentageCircle(percent: value).accessibilityPercent(locale: Self.english) == "0%")
            #expect(PercentView(value: value).accessibilityPercent(locale: Self.english) == "0%")
            #expect(try bitmap(PercentageCircle(percent: value)) == bitmap(PercentageCircle(percent: 0)))
            #expect(try bitmap(PercentView(value: value)) == bitmap(PercentView(value: 0)))
        }

        @Test func `a fraction stays on one line inside a small percentage circle`() throws {
            let circle = try bitmap(PercentageCircle(percent: 1.0 / 3, radius: 25))

            let inkedRows = (6 ..< 44).filter { y in (15 ..< 35).contains { circle.pixel(x: $0, y: y).alpha > 60 } }

            #expect(try #require(inkedRows.last) - #require(inkedRows.first) < 18)
        }

        @Test func `percent view is as wide and high as its radius parameter`() throws {
            let view = try bitmap(PercentView(value: 0.5, radius: 60))

            #expect(view.width == 60)
            #expect(view.height == 60)
        }

        @Test func `progress views use the primary color of the theme`() throws {
            var red = ThemeDefinition()
            red.primary = ThemeColor(light: .red, dark: .red)
            var green = ThemeDefinition()
            green.primary = ThemeColor(light: .green, dark: .green)

            let circle = PercentageCircle(percent: 0.5)
            #expect(try bitmap(circle.environment(\.themeDefinition, red)) != bitmap(circle.environment(\.themeDefinition, green)))
            let segment = PercentView(value: 0.5)
            #expect(try bitmap(segment.environment(\.themeDefinition, red)) != bitmap(segment.environment(\.themeDefinition, green)))
        }

        private func bitmap(_ view: some View) throws -> RenderedBitmap {
            try #require(RenderedBitmap(rendering: view.environment(\.locale, Self.english)))
        }

        #if os(iOS)
            @Test func `percent view is announced with its percentage`() throws {
                let elements = AccessibilityTree.elements(of: PercentView(value: 0.4).environment(\.locale, Self.english))

                let element = try #require(elements.first)
                #expect(elements.count == 1)
                #expect(element.value == "40%")
            }

            @Test func `percentage circle is announced with its percentage`() throws {
                let elements = AccessibilityTree.elements(of: PercentageCircle(percent: 0).environment(\.locale, Self.english))

                let element = try #require(elements.first)
                #expect(elements.count == 1)
                #expect(element.label != "-")
                #expect(element.value == "0%")
            }
        #endif
    }
#endif
