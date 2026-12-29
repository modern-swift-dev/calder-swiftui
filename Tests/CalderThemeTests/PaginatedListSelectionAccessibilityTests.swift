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

        @Test func `a selected item that isn't loaded counts towards the limit`() {
            let source = PaginatedList.DataSource(items: [Entry(id: 1)])
            let list = PaginatedList.Selection(
                isPresented: .constant(true),
                selection: .constant([Entry(id: 45)]),
                mode: .multi(max: 1),
                model: source
            ) { entry in
                Text(verbatim: "Row \(entry.id)")
            }

            let row = AccessibilityTree.elements(of: list).first { $0.label == "Row 1" }

            #expect(row?.traits.contains(.notEnabled) == true)
        }
    }
#endif
