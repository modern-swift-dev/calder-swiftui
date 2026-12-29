#if canImport(SwiftUI)
    import CalderTheme
    import SwiftUI
    import Testing

    /// Renders rows 200 points wide, so their accessory is within 40 points of the trailing edge.
    @MainActor struct LayoutDirectionTests {
        /// The pixels per point of the bitmaps.
        private static let scale = 4

        private func bitmap(of view: some View, _ direction: LayoutDirection, sizeClass: UserInterfaceSizeClass = .compact) throws -> RenderedBitmap {
            let renderer = ImageRenderer(
                content: view.frame(width: 200)
                    .background(.white)
                    .environment(\.layoutDirection, direction)
                    .environment(\.horizontalSizeClass, sizeClass)
                    .environment(\.colorScheme, .light)
            )
            renderer.scale = CGFloat(Self.scale)
            return try #require(RenderedBitmap(attempting: { renderer.cgImage }))
        }

        private func trailingChevron(of view: some View, _ direction: LayoutDirection, rows: Range<Int>? = nil) throws -> ChevronDirection? {
            let bitmap = try bitmap(of: view, direction)
            let columns = direction == .leftToRight ? 160 ..< 194 : 6 ..< 40
            let rows = rows ?? 6 ..< bitmap.height / Self.scale - 6
            return ChevronDirection(
                in: bitmap,
                columns: columns.lowerBound * Self.scale ..< columns.upperBound * Self.scale,
                rows: rows.lowerBound * Self.scale ..< rows.upperBound * Self.scale
            )
        }

        @Test(arguments: [(LayoutDirection.leftToRight, ChevronDirection.right), (.rightToLeft, .left)])
        func `the chevron of a card row points away from its title`(direction: LayoutDirection, expected: ChevronDirection) throws {
            #expect(try trailingChevron(of: ListRow(title: "Row", background: Color.white), direction) == expected)
        }

        @Test(arguments: [(LayoutDirection.leftToRight, ChevronDirection.right), (.rightToLeft, .left)])
        func `the default chevron of a responsive form field points away from its name`(direction: LayoutDirection, expected: ChevronDirection) throws {
            #expect(try trailingChevron(of: FormFieldResponsive(name: "Row"), direction) == expected)
        }

        #if !os(watchOS) && !os(tvOS)
            @Test(arguments: [
                (LayoutDirection.leftToRight, false, ChevronDirection.right),
                (.rightToLeft, false, .left),
                (.leftToRight, true, .down),
                (.rightToLeft, true, .down)
            ])
            func `the chevron of a disclosure group points away from its label, or down when expanded`(
                direction: LayoutDirection,
                isExpanded: Bool,
                expected: ChevronDirection
            ) throws {
                let group = DisclosureGroup("Group", isExpanded: .constant(isExpanded)) {
                    Color.white.frame(height: 40)
                }
                .disclosureGroupStyle(ThemedDisclosureGroupStyle())

                // The label is the first line, whatever is below it.
                #expect(try trailingChevron(of: group, direction, rows: 4 ..< 28) == expected)
            }
        #endif

        @Test(arguments: [UserInterfaceSizeClass.compact, .regular])
        func `the image of a list row isn't mirrored`(sizeClass: UserInterfaceSizeClass) throws {
            let image = try TileTests.leftBarImage()
            let row = ListRow<Text, Never, Never>(content: { Text("Row") }, accessory: image)

            try expectLeftBar(in: bitmap(of: row, .rightToLeft, sizeClass: sizeClass), imageX: 16)
        }

        @Test(arguments: [UserInterfaceSizeClass.compact, .regular])
        func `the image of a responsive form field isn't mirrored`(sizeClass: UserInterfaceSizeClass) throws {
            let field = try FormFieldResponsive(name: "Row", accessory: TileTests.leftBarImage())

            try expectLeftBar(in: bitmap(of: field, .rightToLeft, sizeClass: sizeClass), imageX: 12)
        }

        /// Expects the 20-point-wide image, whose leading edge is at `imageX`, to be opaque only at its left.
        private func expectLeftBar(in bitmap: RenderedBitmap, imageX: Int) {
            let y = bitmap.height / 2
            let background = bitmap.pixel(x: (imageX - 4) * Self.scale, y: y)

            #expect(!bitmap.pixel(x: (imageX + 2) * Self.scale, y: y).isClose(to: background))
            #expect(bitmap.pixel(x: (imageX + 17) * Self.scale, y: y).isClose(to: background))
        }
    }
#endif
