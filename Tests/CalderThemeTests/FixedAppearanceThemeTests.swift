#if canImport(SwiftUI)
    import CalderTheme
    import SwiftUI
    import Testing

    /// `darkTheme` and `lightTheme` keep their appearance, whatever the color scheme of the view that uses them.
    @MainActor struct FixedAppearanceThemeTests {
        /// The scheme of the environment and of the theme that a view reads from it.
        private static let mismatches: [(environment: ColorScheme, theme: ColorScheme)] = [(.light, .dark), (.dark, .light)]

        private static let colors: [(name: String, color: KeyPath<Theme, Color>)] = [
            ("primary", \.primary), ("textOverPrimary", \.textOverPrimary),
            ("secondary", \.secondary), ("textOverSecondary", \.textOverSecondary),
            ("background1", \.background1), ("background2", \.background2), ("background3", \.background3),
            ("text1", \.text1), ("text2", \.text2), ("text3", \.text3),
            ("textField", \.textField), ("textFieldEdit", \.textFieldEdit), ("textFieldPlaceholder", \.textFieldPlaceholder),
            ("success", \.success), ("textOverSuccess", \.textOverSuccess),
            ("inProgress", \.inProgress), ("textOverInProgress", \.textOverInProgress),
            ("warning", \.warning), ("textOverWarning", \.textOverWarning),
            ("error", \.error), ("textOverError", \.textOverError),
            ("info", \.info), ("textOverInfo", \.textOverInfo),
            ("inactive", \.inactive), ("textOverInactive", \.textOverInactive),
            ("border", \.border), ("shadow", \.shadow)
        ]

        @Test func `every default color has the value of the theme's own appearance`() {
            for (environmentScheme, themeScheme) in Self.mismatches {
                let environment = Self.environment(environmentScheme)
                let theme = themeScheme == .dark ? environment.darkTheme : environment.lightTheme
                // A view in the matching appearance shows the expected values.
                let matching = Self.environment(themeScheme)

                for (name, color) in Self.colors {
                    let shown = theme[keyPath: color].resolve(in: environment)
                    let expected = matching.theme[keyPath: color].resolve(in: matching)
                    #expect(Self.isClose(shown, expected), "\(name) of the \(themeScheme) theme is \(shown) instead of \(expected)")
                }
            }
        }

        // visionOS and watchOS have a single appearance.
        #if !os(visionOS) && !os(watchOS)
            @Test func `a dark card on a light screen is dark with light text`() throws {
                let card = HStack(spacing: 0) {
                    ThemeReader { theme in theme.background1 }
                    ThemeReader { theme in theme.background1.overlay(theme.text1) }
                }
                .frame(width: 40, height: 20)
                .environment(\.colorScheme, .light)
                let bitmap = try #require(RenderedBitmap(rendering: card))

                #expect(bitmap.pixel(x: 10, y: 10).red < 60)
                #expect(bitmap.pixel(x: 30, y: 10).red > 200)
            }
        #endif

        @Test func `the regular theme follows the color scheme of the view that uses its colors`() {
            let light = Self.environment(.light)
            let dark = Self.environment(.dark)

            for (name, color) in Self.colors where ["background1", "text1", "border"].contains(name) {
                #expect(light.theme[keyPath: color].resolve(in: dark) == dark.theme[keyPath: color].resolve(in: dark), "\(name)")
            }
        }

        @Test func `fixed colors of a custom theme are returned unchanged`() {
            let light = Color(red: 0.1, green: 0.2, blue: 0.3)
            let dark = Color(.displayP3, red: 0.9, green: 0.8, blue: 0.7)
            var environment = Self.environment(.light)
            environment.themeDefinition.primary = ThemeColor(light: light, dark: dark)
            environment.themeDefinition.text1 = ThemeColor(light: light)

            #expect(environment.lightTheme.primary == light)
            #expect(environment.darkTheme.primary == dark)
            #expect(environment.darkTheme.text1 == light)
        }

        private struct ThemeReader<Content: View>: View {
            @Environment(\.darkTheme) private var theme
            @ViewBuilder let content: (Theme) -> Content

            var body: some View {
                content(theme)
            }
        }

        private static func environment(_ scheme: ColorScheme) -> EnvironmentValues {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            return environment
        }

        private static func isClose(_ first: Color.Resolved, _ second: Color.Resolved) -> Bool {
            abs(first.red - second.red) < 0.005 && abs(first.green - second.green) < 0.005
                && abs(first.blue - second.blue) < 0.005 && abs(first.opacity - second.opacity) < 0.005
        }
    }
#endif
