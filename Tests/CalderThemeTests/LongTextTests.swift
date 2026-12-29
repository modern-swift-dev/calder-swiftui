#if canImport(SwiftUI)
    import CalderTheme
    import SFSafeSymbols
    import SwiftUI
    import Testing

    /// Checks views whose label wraps or whose text is large. Dynamic Type sizes only have an effect outside macOS.
    @MainActor struct LongTextTests {
        private func isDark(_ pixel: RenderedBitmap.Pixel) -> Bool {
            pixel.red < 128
        }

        /// The positions of the dark pixels of a bitmap.
        private func ink(of bitmap: RenderedBitmap) -> [CGPoint] {
            (0 ..< bitmap.width).flatMap { x in (0 ..< bitmap.height).map { CGPoint(x: x, y: $0) } }
                .filter { isDark(bitmap.pixel(x: Int($0.x), y: Int($0.y))) }
        }

        @Test(arguments: [
            ("In progress since yesterday", DynamicTypeSize.accessibility5, CGFloat(360)),
            ("In progress today", .accessibility5, 200),
            ("Waiting for the approval of the regional manager", .large, 90)
        ])
        func `a wrapped status pill shows its whole label on its background`(label: String, size: DynamicTypeSize, width: CGFloat) throws {
            func bitmap(_ view: some View) throws -> RenderedBitmap {
                try #require(RenderedBitmap(
                    rendering: view
                        .frame(width: width)
                        .fixedSize(horizontal: false, vertical: true)
                        .background(.white)
                        .environment(\.dynamicTypeSize, size)
                ))
            }
            let text = try bitmap(Text(label).font(.caption).foregroundStyle(.black).padding(.horizontal, 12).padding(.vertical, 4))
            let pill = try bitmap(StatusPill(text: label, background: .white, foreground: .black))
            let shape = try bitmap(StatusPill(text: label, background: .black, foreground: .clear))
            let ink = ink(of: text)

            try #require(!ink.isEmpty)
            try #require(pill.height == text.height && shape.height == text.height)
            #expect(ink.allSatisfy { isDark(pill.pixel(x: Int($0.x), y: Int($0.y))) })
            #expect(ink.allSatisfy { isDark(shape.pixel(x: Int($0.x), y: Int($0.y))) })
        }

        @Test func `each line of a state message is centred`() throws {
            let view = GenericStateView(state: .error("WWWWWWWWWWWW\nI")) { EmptyView() }
                .frame(width: 200)
                .background(.white)
                .environment(\.colorScheme, .light)
            let ink = ink(of: try #require(RenderedBitmap(rendering: view)))

            // The bottom of the short second line.
            let bottom = try #require(ink.map(\.y).max())
            let columns = ink.filter { $0.y == bottom }.map(\.x)
            #expect(abs(columns.reduce(0, +) / CGFloat(columns.count) - 100) < 3)
        }

        #if !os(macOS)
            @Test func `the default framed icon grows with the text`() throws {
                func width(_ icon: FramedIcon, _ size: DynamicTypeSize) throws -> Int {
                    try #require(RenderedBitmap(rendering: icon.environment(\.dynamicTypeSize, size))).width
                }

                // The text size at which scaled values aren't changed.
                #if os(watchOS)
                    let standard = DynamicTypeSize.xLarge
                #else
                    let standard = DynamicTypeSize.large
                #endif
                #expect(try width(FramedIcon(symbol: .eye), standard) == 40)
                #expect(try width(FramedIcon(symbol: .eye), .accessibility5) > 50)
                #expect(try width(FramedIcon(icon: Image(systemSymbol: .eye)), .accessibility5) > 50)
                #expect(try width(FramedIcon(symbol: .eye, size: 40), .accessibility5) == 40)
                #expect(try width(FramedIcon(icon: Image(systemSymbol: .eye), size: 40), .accessibility5) == 40)

                var resized = FramedIcon(symbol: .eye)
                #expect(resized.size == 40)
                resized.size = 30
                #expect(try width(resized, .accessibility5) == 30)
            }

            @Test func `the icon of a card row grows with the text`() throws {
                func iconWidth(_ size: DynamicTypeSize) throws -> CGFloat {
                    let row = ListRow(icon: .squareFill, title: " ", background: Color.white, showChevron: false)
                        .frame(width: 300)
                        .environment(\.colorScheme, .light)
                        .environment(\.dynamicTypeSize, size)
                    let bitmap = try #require(RenderedBitmap(rendering: row))
                    // The icon is the only ink of the middle line, inside the border.
                    let columns = (4 ..< bitmap.width - 4).filter { bitmap.pixel(x: $0, y: bitmap.height / 2).red < 200 }
                    return CGFloat(columns.count)
                }

                let large = try iconWidth(.large)
                #expect((15 ... 20).contains(large))
                // Text grows less on watchOS than on the other platforms.
                #expect(try iconWidth(.accessibility5) > 1.25 * large)
            }
        #endif
    }
#endif
