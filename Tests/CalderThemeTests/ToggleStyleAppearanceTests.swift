// The toggle styles use a plain button, which tvOS doesn't draw into an image.
#if canImport(SwiftUI) && !os(tvOS)
    import CalderSwiftUI
    import CalderTheme
    import SwiftUI
    import Testing

    @MainActor struct ToggleStyleAppearanceTests {
        enum Style: String, CaseIterable {
            case checkbox
            case radio
            case themedPrimary
            case themedSecondary
            case themedTertiary
            case themedPill
            case themedLink
            case themedRound

            /// The styles documented as outlined or filled.
            static let outlinedOrFilled: [Style] = [.themedPrimary, .themedSecondary, .themedPill, .themedRound]
        }

        private struct Source: Identifiable {
            let id: Int
            let isOn: Binding<Bool>
        }

        @Test(arguments: Style.outlinedOrFilled, [ColorScheme.light, .dark])
        func `an off toggle stands out from the page`(style: Style, scheme: ColorScheme) throws {
            for hex in scheme == .light ? ["#FFFFFF", "#F2F2F7"] : ["#000000", "#1C1C1E"] {
                let page = try #require(Color(rgb: hex))
                // A clear label leaves only the outline and fill to see.
                let toggle = Self.toggle(style, states: [false]) { Color.clear.frame(width: 40, height: 40) }
                let bitmap = try #require(RenderedBitmap(rendering: toggle.padding(4).background(page).environment(\.colorScheme, scheme)))

                let corner = bitmap.pixel(x: 0, y: 0)
                let middleRow = (0 ..< bitmap.width).map { bitmap.pixel(x: $0, y: bitmap.height / 2) }
                #expect(middleRow.contains { !$0.isClose(to: corner, tolerance: 20) }, "on \(hex)")
            }
        }

        @Test(arguments: Style.allCases)
        func `a mixed toggle looks different from on and off`(style: Style) throws {
            let label = { Text(verbatim: "All") }
            let mixed = try #require(RenderedBitmap(rendering: Self.toggle(style, states: [true, false], label: label)))
            let mixedOffFirst = try #require(RenderedBitmap(rendering: Self.toggle(style, states: [false, true], label: label)))
            let on = try #require(RenderedBitmap(rendering: Self.toggle(style, states: [true, true], label: label)))
            let off = try #require(RenderedBitmap(rendering: Self.toggle(style, states: [false, false], label: label)))

            #expect(!on.isClose(to: off, tolerance: 20))
            #expect(!mixed.isClose(to: on, tolerance: 20))
            #expect(!mixed.isClose(to: off, tolerance: 20))
            #expect(mixed.isClose(to: mixedOffFirst))
        }

        /// A toggle that stands for all of `states`, like a "Select all" checkbox.
        @ViewBuilder private static func toggle(_ style: Style, states: [Bool], label: () -> some View) -> some View {
            let sources = states.enumerated().map { Source(id: $0.offset, isOn: .constant($0.element)) }
            let toggle = Toggle(sources: sources, isOn: \.isOn, label: label)
            switch style {
                case .checkbox: toggle.applyCheckboxToggleStyle()
                case .radio: toggle.applyRadioButtonToggleStyle()
                case .themedPrimary: toggle.applyThemedToggleStyle(variant: .primary)
                case .themedSecondary: toggle.applyThemedToggleStyle(variant: .secondary)
                case .themedTertiary: toggle.applyThemedToggleStyle(variant: .tertiary)
                case .themedPill: toggle.applyThemedToggleStyle(variant: .pill)
                case .themedLink: toggle.applyThemedToggleStyle(variant: .link)
                case .themedRound: toggle.applyThemedToggleStyle(variant: .round)
            }
        }
    }
#endif
