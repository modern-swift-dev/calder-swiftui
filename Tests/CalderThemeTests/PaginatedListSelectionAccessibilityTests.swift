#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct PaginatedListSelectionAccessibilityTests {
        private struct Entry: Identifiable, Sendable {
            let id: Int
        }

        @MainActor private final class SelectionState {
            var selection: [Entry] = []
        }

        @Test func `activating a row selects its item after the list changed`() {
            let source = PaginatedList.DataSource(items: [Entry(id: 1), Entry(id: 2)])
            let state = SelectionState()
            let list = PaginatedList.Selection(
                isPresented: .constant(true),
                selection: Binding(get: { state.selection }, set: { state.selection = $0 }),
                mode: .multi(max: nil),
                model: source
            ) { entry in
                Text(verbatim: "Row \(entry.id)")
            }

            let activated = AccessibilityTree.activate("Row 2", in: list) {
                source.upsert(Entry(id: 0), append: false)
            }

            #expect(activated)
            #expect(state.selection.map(\.id) == [2])
        }
    }
#endif
