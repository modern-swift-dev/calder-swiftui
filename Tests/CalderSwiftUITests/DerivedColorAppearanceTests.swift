#if canImport(SwiftUI) && !os(watchOS)
    import CalderSwiftUI
    import SwiftUI
    import Testing

    /// Colors and gradients derived from a dynamic color follow the appearance like the color itself does.
    @Suite(.serialized)
    @MainActor struct DerivedColorAppearanceTests {

        /// An 80% gray in light mode and a 20% gray in dark mode.
        private static let base = Color.adaptiveGray(light: 0.8, dark: 0.2)

        // MARK: - Colors

        @Test func `darken follows the appearance`() {
            Self.expect(Self.base.darken(amount: 0.5), light: 0.4, dark: 0.1)
        }

        @Test func `lighten follows the appearance`() {
            Self.expect(Self.base.lighten(amount: 0.5), light: 0.9, dark: 0.6)
        }

        @Test func `brighten follows the appearance`() {
            Self.expect(Self.base.brighten(amount: 0.25), light: 1, dark: 0.25)
        }

        @Test func `dim follows the appearance`() {
            Self.expect(Self.base.dim(amount: 0.5), light: 0.4, dark: 0.1)
        }

        @Test func `a color derived from a fixed color is the same in every appearance`() {
            let fixed = Color(red: 0.8, green: 0.8, blue: 0.8)

            Self.expect(fixed.darken(amount: 0.5), light: 0.4, dark: 0.4)
            Self.expect(fixed.lighten(amount: 0.5), light: 0.9, dark: 0.9)
            Self.expect(fixed.brighten(amount: 0.25), light: 1, dark: 1)
            Self.expect(fixed.dim(amount: 0.5), light: 0.4, dark: 0.4)
            #expect(fixed.darken(amount: 0.5) == fixed.darken(amount: 0.5))
        }

        // MARK: - Gradients

        @Test func `gradients use the color scheme of an overridden subtree`() throws {
            let view = HStack(spacing: 0) {
                VStack(spacing: 0) {
                    Rectangle().fill(LinearGradient(darken: Self.base, amount: 0.5))
                    Rectangle().fill(LinearGradient(lighten: Self.base, amount: 0.5))
                }
                .environment(\.colorScheme, .light)
                VStack(spacing: 0) {
                    Rectangle().fill(LinearGradient(darken: Self.base, amount: 0.5))
                    Rectangle().fill(LinearGradient(lighten: Self.base, amount: 0.5))
                }
                .environment(\.colorScheme, .dark)
            }
            let bitmap = try #require(RenderedBitmap(rendering: view.frame(width: 20, height: 1000)))

            Self.expect(bitmap.pixel(x: 5, y: 499), gray: 102)
            Self.expect(bitmap.pixel(x: 5, y: 999), gray: 230)
            Self.expect(bitmap.pixel(x: 15, y: 499), gray: 26)
            Self.expect(bitmap.pixel(x: 15, y: 999), gray: 153)
        }

        @Test func `a displayed gradient follows an appearance switch`() async throws {
            let host = HostedView(Rectangle().fill(LinearGradient(darken: Self.base, amount: 0.5)), size: CGSize(width: 20, height: 400))
            defer { host.close() }

            host.setAppearance(.light)
            let light = try #require(await host.bitmap { $0.pixel(x: 10, y: 0).isClose(to: .gray(204), tolerance: 6) })
            Self.expect(light.pixel(x: 10, y: 0), gray: 204)
            Self.expect(light.pixel(x: 10, y: light.height - 1), gray: 102)

            host.setAppearance(.dark)
            let dark = try #require(await host.bitmap { $0.pixel(x: 10, y: 0).isClose(to: .gray(51), tolerance: 6) })
            Self.expect(dark.pixel(x: 10, y: 0), gray: 51)
            Self.expect(dark.pixel(x: 10, y: dark.height - 1), gray: 26)
        }

        // MARK: - Text color

        @Test func `text color is legible in each appearance`() {
            // White on dark gray and black on light gray.
            Self.expect(Self.base.textColor, light: 0, dark: 1)
            Self.expect(Color.adaptiveGray(light: 0.2, dark: 0.8).textColor, light: 1, dark: 0)
        }

        // The system background is dark in both color schemes on visionOS.
        #if !os(visionOS)
            @Test func `text color of a system background is legible in each appearance`() {
                Self.expect(Color.systemBackground.textColor, light: 0, dark: 1)
            }
        #endif

        @Test func `text color uses the color scheme of an overridden subtree`() throws {
            let view = HStack(spacing: 0) {
                Rectangle().fill(Self.base.textColor).environment(\.colorScheme, .light)
                Rectangle().fill(Self.base.textColor).environment(\.colorScheme, .dark)
            }
            let bitmap = try #require(RenderedBitmap(rendering: view.frame(width: 20, height: 10)))

            Self.expect(bitmap.pixel(x: 5, y: 5), gray: 0)
            Self.expect(bitmap.pixel(x: 15, y: 5), gray: 255)
        }

        @Test func `a displayed text color follows an appearance switch`() async throws {
            // The top half shows the background and the bottom half its text color.
            let view = VStack(spacing: 0) {
                Rectangle().fill(Self.base)
                Rectangle().fill(Self.base.textColor)
            }
            let host = HostedView(view, size: CGSize(width: 20, height: 400))
            defer { host.close() }

            host.setAppearance(.light)
            let light = try #require(await host.bitmap { $0.pixel(x: 10, y: 100).isClose(to: .gray(204), tolerance: 6) })
            Self.expect(light.pixel(x: 10, y: 100), gray: 204)
            Self.expect(light.pixel(x: 10, y: 300), gray: 0)

            host.setAppearance(.dark)
            let dark = try #require(await host.bitmap { $0.pixel(x: 10, y: 100).isClose(to: .gray(51), tolerance: 6) })
            Self.expect(dark.pixel(x: 10, y: 100), gray: 51)
            Self.expect(dark.pixel(x: 10, y: 300), gray: 255)
        }

        // MARK: - Helpers

        private static func expect(_ color: Color, light: Float, dark: Float, sourceLocation: SourceLocation = #_sourceLocation) {
            #expect(abs(color.resolve(in: .light).red - light) < 0.01, sourceLocation: sourceLocation)
            #expect(abs(color.resolve(in: .dark).red - dark) < 0.01, sourceLocation: sourceLocation)
        }

        private static func expect(_ pixel: RenderedBitmap.Pixel, gray: UInt8, sourceLocation: SourceLocation = #_sourceLocation) {
            #expect(pixel.isClose(to: .gray(gray), tolerance: 6), "\(pixel)", sourceLocation: sourceLocation)
        }
    }

    private extension RenderedBitmap.Pixel {
        static func gray(_ level: UInt8) -> Self {
            Self(red: level, green: level, blue: level, alpha: 255)
        }
    }
#endif
