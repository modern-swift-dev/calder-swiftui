#if os(macOS)
    import AppKit
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct PaginatedListRowBindingHostedTests {
        private struct Entry: Identifiable, Equatable, Sendable {
            let id: Int
            var title: String
        }

        private enum ListKind: CaseIterable {
            case continuous
            case grouped
        }

        /// How the list changes while a row waits to write.
        private enum ListChange: CaseIterable {
            case insertion
            case removal
            case move
            case refresh
        }

        /// The first binding each row received, as captured by an asynchronous task in that row.
        @MainActor private final class RowBindings {
            private(set) var bindings: [Int: Binding<Entry>] = [:]

            func row(for binding: Binding<Entry>) -> Text {
                let entry = binding.wrappedValue
                if bindings[entry.id] == nil {
                    bindings[entry.id] = binding
                }
                return Text(verbatim: entry.title)
            }
        }

        @Test(arguments: ListKind.allCases, ListChange.allCases)
        private func `a late write reaches the same item after the list changed`(kind: ListKind, change: ListChange) async throws {
            let source = PaginatedList.DataSource(items: [
                Entry(id: 1, title: "one"),
                Entry(id: 2, title: "two"),
                Entry(id: 3, title: "three")
            ])
            let row = try #require(captureRows(of: source, in: kind).bindings[2])

            let expected: [Entry]
            switch change {
                case .insertion:
                    source.upsert(Entry(id: 0, title: "zero"), append: false)
                    expected = [Entry(id: 0, title: "zero"), Entry(id: 1, title: "one"), Entry(id: 2, title: "saved"), Entry(id: 3, title: "three")]
                case .removal:
                    source.remove(id: 1)
                    expected = [Entry(id: 2, title: "saved"), Entry(id: 3, title: "three")]
                case .move:
                    source.append(item: Entry(id: 1, title: "one"), after: 3)
                    expected = [Entry(id: 2, title: "saved"), Entry(id: 3, title: "three"), Entry(id: 1, title: "one")]
                case .refresh:
                    await source.configureAndLoad {
                        PaginatedList.Results(results: [Entry(id: 3, title: "three"), Entry(id: 2, title: "fresh")])
                    } nextPageLoader: { _ in
                        PaginatedList.Results(results: [])
                    }
                    #expect(row.wrappedValue == Entry(id: 2, title: "fresh"))
                    expected = [Entry(id: 3, title: "three"), Entry(id: 2, title: "saved")]
            }
            row.wrappedValue.title = "saved"

            #expect(source.items == expected)
            #expect(row.wrappedValue == Entry(id: 2, title: "saved"))
        }

        @Test(arguments: ListKind.allCases)
        private func `a late write to an item that is gone does nothing`(kind: ListKind) throws {
            let source = PaginatedList.DataSource(items: [Entry(id: 1, title: "one"), Entry(id: 2, title: "two")])
            let row = try #require(captureRows(of: source, in: kind).bindings[2])

            row.wrappedValue.title = "edited"
            source.replaceAll(values: [Entry(id: 1, title: "one")])
            #expect(row.wrappedValue == Entry(id: 2, title: "edited"))
            row.wrappedValue.title = "saved"

            #expect(source.items == [Entry(id: 1, title: "one")])
            #expect(row.wrappedValue == Entry(id: 2, title: "edited"))
        }

        /// Hosts the list long enough for its rows to receive their bindings.
        private func captureRows(of source: PaginatedList.DataSource<Entry>, in kind: ListKind) -> RowBindings {
            let rows = RowBindings()
            let list = Group {
                switch kind {
                    case .continuous:
                        PaginatedList.Continuous(dataSource: source) { entry in
                            rows.row(for: entry)
                        }
                    case .grouped:
                        PaginatedList.Grouped(dataSource: source, groupBy: { _ in "All" }, viewFactory: { entry in
                            rows.row(for: entry)
                        })
                }
            }
            _ = NSApplication.shared
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 800), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: list)
            window.contentView?.layoutSubtreeIfNeeded()
            window.close()
            return rows
        }
    }
#endif
