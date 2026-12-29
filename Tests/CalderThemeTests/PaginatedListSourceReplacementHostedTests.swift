#if os(macOS)
    import AppKit
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct PaginatedListSourceReplacementHostedTests {
        struct Entry: Identifiable, Sendable {
            let id: Int
        }

        private enum ListKind: CaseIterable {
            case continuous
            case grouped
            case selection
        }

        /// The data source of a list that stays on screen, as chosen in a category picker.
        @Observable @MainActor final class Category {
            var source: PaginatedList.DataSource<Entry>

            init(source: PaginatedList.DataSource<Entry>) {
                self.source = source
            }
        }

        /// Serves two pages with one item each: `firstID` and the ID after it.
        @MainActor private final class Server {
            private(set) var firstPageRequests = 0
            private(set) var nextPageRequests = 0
            private let firstID: Int
            private let holdsNextPage: Bool

            init(firstID: Int, holdsNextPage: Bool = false) {
                self.firstID = firstID
                self.holdsNextPage = holdsNextPage
            }

            func makeSource() async -> PaginatedList.DataSource<Entry> {
                let source = PaginatedList.DataSource<Entry>(items: [])
                await source.configureAndLoad { [self] in
                    firstPageRequests += 1
                    return PaginatedList.Results(next: nil, hasNext: true, results: [Entry(id: firstID)])
                } nextPageLoader: { [self] _ in
                    nextPageRequests += 1
                    if holdsNextPage {
                        try await Task.sleep(for: .seconds(60))
                    }
                    return PaginatedList.Results(results: [Entry(id: firstID + 1)])
                }
                return source
            }
        }

        private struct CategoryList: View {
            let category: Category
            let kind: ListKind

            var body: some View {
                switch kind {
                    case .continuous:
                        PaginatedList.Continuous(dataSource: category.source) { entry in
                            Text(verbatim: "\(entry.wrappedValue.id)")
                        }
                    case .grouped:
                        PaginatedList.Grouped(dataSource: category.source, groupBy: { _ in "All" }, viewFactory: { entry in
                            Text(verbatim: "\(entry.wrappedValue.id)")
                        })
                    case .selection:
                        PaginatedList.Selection(
                            isPresented: .constant(true),
                            selection: .constant([]),
                            mode: .multi(max: nil),
                            model: category.source
                        ) { entry in
                            Text(verbatim: "\(entry.id)")
                        }
                }
            }
        }

        @Test(arguments: ListKind.allCases)
        private func `replacing the data source requests its missing first page`(kind: ListKind) async throws {
            let old = PaginatedList.DataSource(items: [Entry(id: 1)])
            let server = Server(firstID: 100)
            let new = await server.makeSource()
            new.removeAll()
            #expect(server.firstPageRequests == 1)

            let category = Category(source: old)
            let window = makeWindow(rootView: CategoryList(category: category, kind: kind))
            defer { window.close() }
            let content = try #require(window.contentView)

            category.source = new
            _ = await settles(content) { new.items.count == 2 }

            #expect(server.firstPageRequests == 2)
            #expect(new.items.map(\.id) == [100, 101])
        }

        @Test(arguments: ListKind.allCases)
        private func `the loading row requests the next page of the new data source only`(kind: ListKind) async throws {
            let oldServer = Server(firstID: 1, holdsNextPage: true)
            let newServer = Server(firstID: 100)
            let old = await oldServer.makeSource()
            let new = await newServer.makeSource()

            let category = Category(source: old)
            let window = makeWindow(rootView: CategoryList(category: category, kind: kind))
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { oldServer.nextPageRequests == 1 })

            category.source = new
            _ = await settles(content) { !new.hasNext }

            #expect(new.items.map(\.id) == [100, 101])
            #expect(newServer.nextPageRequests == 1)
            #expect(newServer.firstPageRequests == 1)
            #expect(oldServer.nextPageRequests == 1)
        }

        private func makeWindow(rootView: some View) -> NSWindow {
            _ = NSApplication.shared
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 800), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: rootView)
            window.contentView?.layoutSubtreeIfNeeded()
            return window
        }

        private func settles(_ content: NSView, until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< 100 {
                content.layoutSubtreeIfNeeded()
                if condition() {
                    return true
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }
    }
#endif
