#if canImport(SwiftUI)
    import CalderTheme
    import SwiftUI
    import Testing

    @MainActor struct FormTextTests {
        private func bitmap(of view: some View, width: CGFloat, _ size: DynamicTypeSize) throws -> RenderedBitmap {
            try #require(RenderedBitmap(
                rendering: view
                    .frame(width: width)
                    .background(.white)
                    .environment(\.colorScheme, .light)
                    .environment(\.dynamicTypeSize, size)
            ))
        }

        @Test func `a form field puts its name above its content only at accessibility text sizes`() throws {
            let field = FormField(name: "Name") {
                // Taller than the name on every platform.
                Color(.sRGB, red: 1, green: 0, blue: 0).frame(width: 40, height: 100)
            }
            func redOrigin(_ size: DynamicTypeSize) throws -> CGPoint {
                let bitmap = try bitmap(of: field, width: 390, size)
                let red = (0 ..< bitmap.width).flatMap { x in (0 ..< bitmap.height).map { (x: x, y: $0) } }
                    .filter { bitmap.pixel(x: $0.x, y: $0.y).isClose(to: .init(red: 255, green: 0, blue: 0, alpha: 255)) }
                return try CGPoint(x: #require(red.map(\.x).min()), y: #require(red.map(\.y).min()))
            }

            // 12 points of padding on each side.
            #expect(try redOrigin(.xxxLarge) == CGPoint(x: 338, y: 12))
            let stacked = try redOrigin(.accessibility1)
            #expect(stacked.x == 12)
            #expect(stacked.y > 24)
        }

        @Test func `a form header shows its whole title only at accessibility text sizes`() throws {
            func height(_ title: String, _ size: DynamicTypeSize) throws -> Int {
                try bitmap(of: FormHeader(title: title, mandatory: true), width: 100, size).height
            }

            #expect(try height("Personal information", .xxxLarge) == height("P", .xxxLarge))
            #expect(try height("Personal information", .accessibility1) >= 2 * height("P", .accessibility1) - 4)
        }

        @Test func `each line of a wrapped form button title is centred`() throws {
            let bitmap = try bitmap(of: FormButton(text: "WWWWWWWWWWWW\nI", destructive: true) {}, width: 300, .large)
            let background = bitmap.pixel(x: 150, y: 2)
            let ink = (0 ..< bitmap.height).map { y in
                (20 ..< bitmap.width - 20).filter { !bitmap.pixel(x: $0, y: y).isClose(to: background, tolerance: 60) }
            }

            // The bottom of the short second line.
            let columns = try #require(ink.last { !$0.isEmpty })
            #expect(abs(Double(columns.reduce(0, +)) / Double(columns.count) - 150) < 4)
        }
    }
#endif
