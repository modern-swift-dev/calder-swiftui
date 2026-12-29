#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct PaginatedListSpacerAccessibilityTests {
        private struct Entry: Identifiable, Sendable {
            let id: Int
        }

        /// The accessibility tree reports the rows of a list more than once, so the tests compare sets of labels.
        private let source = PaginatedList.DataSource(items: [Entry(id: 1), Entry(id: 2)])

        @Test func `a continuous list exposes only its rows`() {
            let elements = AccessibilityTree.elements(of: PaginatedList.Continuous(dataSource: source) { entry in
                Text(verbatim: "Row \(entry.wrappedValue.id)")
            })

            #expect(Set(elements.map(\.label)) == ["Row 1", "Row 2"])
        }

        @Test func `a grouped list exposes only its header and rows`() {
            let elements = AccessibilityTree.elements(of: PaginatedList.Grouped(dataSource: source, groupBy: { _ in "All" }, viewFactory: { entry in
                Text(verbatim: "Row \(entry.wrappedValue.id)")
            }))

            #expect(Set(elements.map(\.label)) == ["All", "Row 1", "Row 2"])
        }

        @Test func `a selection list exposes only its rows`() {
            let elements = AccessibilityTree.elements(of: PaginatedList.Selection(
                isPresented: .constant(true),
                selection: .constant([]),
                mode: .multi(max: nil),
                model: source
            ) { entry in
                Text(verbatim: "Row \(entry.id)")
            })

            #expect(Set(elements.map(\.label)) == ["Row 1", "Row 2"])
        }
    }
#endif
