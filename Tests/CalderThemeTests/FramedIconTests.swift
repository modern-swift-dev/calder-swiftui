#if canImport(SwiftUI)
    import CalderTheme
    import SFSafeSymbols
    import SwiftUI
    import Testing

    @MainActor struct FramedIconTests {
        /// The left edge of the frame, halfway up, which only the background covers.
        private func background(of icon: some View) throws -> RenderedBitmap.Pixel {
            try #require(RenderedBitmap(rendering: icon)).pixel(x: 3, y: 20)
        }

        @Test func `a background passed by the caller is drawn at full opacity`() throws {
            let blue = Color(.sRGB, red: 0, green: 0, blue: 1)

            #expect(try background(of: FramedIcon(symbol: .eye, background: blue)).isClose(to: .init(red: 0, green: 0, blue: 255, alpha: 255)))
            #expect(try background(of: FramedIcon(icon: Image(systemSymbol: .eye), background: blue)).isClose(to: .init(red: 0, green: 0, blue: 255, alpha: 255)))
        }

        @Test func `the default background is half transparent`() throws {
            var definition = ThemeDefinition()
            // The system color of the default theme is clear on visionOS.
            definition.background3 = ThemeColor(light: .white, dark: .white)
            let icon = FramedIcon(symbol: .eye).environment(\.themeDefinition, definition)

            #expect(try background(of: icon).isClose(to: .init(red: 128, green: 128, blue: 128, alpha: 128)))
        }
    }
#endif
