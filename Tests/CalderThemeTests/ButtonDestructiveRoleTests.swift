#if canImport(SwiftUI)
    import CalderTheme
    import SwiftUI
    import Testing

    @MainActor struct ButtonDestructiveRoleTests {
        /// The default error color in light mode, `#C62F2F`.
        private static let error = RenderedBitmap.Pixel(red: 0xC6, green: 0x2F, blue: 0x2F, alpha: 255)

        @Test func `the destructive role looks like a destructive themed variant`() throws {
            let variants: [(plain: ThemedButtonStyle.Variant, destructive: ThemedButtonStyle.Variant)] = [
                (.primary(), .primary(destructive: true)),
                (.secondary(), .secondary(destructive: true)),
                (.tertiary(), .tertiary(destructive: true)),
                (.link(), .link(destructive: true)),
                (.round(), .round(destructive: true))
            ]

            for (plain, destructive) in variants {
                let expected = try Self.render(Button("Delete") {}.applyThemedStyle(variant: destructive))

                #expect(try Self.render(Button("Delete", role: .destructive) {}.applyThemedStyle(variant: plain)).isClose(to: expected), "\(plain)")
                #expect(try Self.render(Button("Delete", role: .destructive) {}.applyThemedStyle(variant: destructive)).isClose(to: expected), "\(plain)")
                #expect(try !Self.render(Button("Delete", role: .cancel) {}.applyThemedStyle(variant: plain)).isClose(to: expected, tolerance: 20), "\(plain)")
            }
        }

        @Test func `a custom style wins over the destructive role`() throws {
            let variants: [ThemedButtonStyle.Variant] = [
                .primary(custom: Color.green),
                .secondary(custom: Color.green),
                .tertiary(custom: Color.green),
                .link(custom: Color.green),
                .round(custom: Color.green),
                .pill(bg: Color.green, fg: Color.black)
            ]

            for variant in variants {
                let expected = try Self.render(Button("Delete") {}.applyThemedStyle(variant: variant))
                #expect(try Self.render(Button("Delete", role: .destructive) {}.applyThemedStyle(variant: variant)).isClose(to: expected), "\(variant)")
            }
        }

        @Test func `the destructive role looks like the destructive bar variant on a filled bar button`() throws {
            let expected = try Self.render(Button("Delete") {}.buttonStyle(BarButtonStyle(variant: .destructive)))

            for variant in [BarButtonStyle.Variant.primary, .destructive] {
                #expect(try Self.render(Button("Delete", role: .destructive) {}.buttonStyle(BarButtonStyle(variant: variant))).isClose(to: expected), "\(variant)")
            }
        }

        @Test(arguments: [ButtonVariantSample.barTitle, .barRegular, .barSecondary])
        func `the destructive role gives the label of other bar buttons the error color`(sample: ButtonVariantSample) throws {
            func labelColor(_ role: ButtonRole?) throws -> RenderedBitmap.Pixel {
                let bitmap = try Self.render(sample.button(role: role, action: {}, label: { Rectangle().frame(width: 20, height: 20) }))
                return bitmap.pixel(x: bitmap.width / 2, y: bitmap.height / 2)
            }

            #expect(try labelColor(.destructive).isClose(to: Self.error, tolerance: 6))
            #expect(try !labelColor(nil).isClose(to: Self.error, tolerance: 6))
        }

        private static func render(_ view: some View) throws -> RenderedBitmap {
            try #require(RenderedBitmap(rendering: view.environment(\.colorScheme, .light)))
        }
    }
#endif
