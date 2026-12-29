#if os(macOS)
    import AppKit
    import CalderTheme
    import Foundation
    import Observation
    import SwiftUI
    import Testing

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct PaginatedListSelectionHostedTests {
        struct Entry: Identifiable, Codable, Sendable {
            let id: Int
            var title: String
        }

        @MainActor private final class SelectionState {
            var selection: [Entry]

            init(selection: [Entry]) {
                self.selection = selection
            }
        }

        @Test func `removing a selected item drops it from the selection and frees the limit`() async throws {
            let source = PaginatedList.DataSource(items: [Entry(id: 1, title: "1"), Entry(id: 2, title: "2"), Entry(id: 3, title: "3")])
            let state = SelectionState(selection: [Entry(id: 1, title: "1"), Entry(id: 2, title: "2")])
            let window = makeWindow(source: source, state: state, mode: .multi(max: 2))
            defer { window.close() }
            let content = try #require(window.contentView)
            await settle(content)

            source.remove(id: 1)
            #expect(await settles(content) { state.selection.map(\.id) == [2] })
        }

        @Test func `reloading drops items that are gone and refreshes stored values`() async throws {
            let source = PaginatedList.DataSource(items: [Entry(id: 1, title: "1"), Entry(id: 2, title: "2")])
            let state = SelectionState(selection: [Entry(id: 1, title: "1"), Entry(id: 2, title: "2")])
            let window = makeWindow(source: source, state: state, mode: .multi(max: nil))
            defer { window.close() }
            let content = try #require(window.contentView)
            await settle(content)

            await source.configureAndLoad {
                PaginatedList.Results(results: [Entry(id: 2, title: "two"), Entry(id: 3, title: "3")])
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }
            #expect(await settles(content) { state.selection.map(\.title) == ["two"] })

            await source.configureAndLoad {
                PaginatedList.Results(results: [Entry(id: 2, title: "updated"), Entry(id: 3, title: "3")])
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }
            #expect(await settles(content) { state.selection.map(\.title) == ["updated"] })
        }

        @Test func `selected items that were never loaded stay selected`() async throws {
            let source = PaginatedList.DataSource<Entry>(items: [])
            let state = SelectionState(selection: [Entry(id: 9, title: "9")])
            let window = makeWindow(source: source, state: state, mode: .multi(max: nil))
            defer { window.close() }
            let content = try #require(window.contentView)

            await source.configureAndLoad {
                PaginatedList.Results(next: nil, hasNext: true, results: [Entry(id: 1, title: "1")])
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [Entry(id: 9, title: "nine")])
            }
            #expect(await settles(content) { state.selection.map(\.title) == ["nine"] })
        }

        @Test func `refreshing keeps selected items while more pages are available`() async throws {
            let server = SelectionServer(pages: [[1, 2], [3, 4]])
            let source = await server.makeSource()
            await source.next()
            let state = SelectionState(selection: [entry(1), entry(4)])
            let window = makeWindow(source: source, state: state, mode: .multi(max: 2))
            defer { window.close() }
            let content = try #require(window.contentView)
            await settle(content)

            // Item 1 left the first page, which has a following page that never loads.
            server.pages = [[2, 5], [1, 3, 4]]
            server.failsNextPage = true
            await source.reload()
            _ = await settles(content) { source.nextPageError != nil }

            #expect(source.hasNext)
            #expect(state.selection.map(\.id) == [1, 4])
        }

        @Test func `refreshing deselects missing items when there are no more pages`() async throws {
            let server = SelectionServer(pages: [[1, 2], [3, 4]])
            let source = await server.makeSource()
            await source.next()
            let state = SelectionState(selection: [entry(1), entry(4), entry(9)])
            let window = makeWindow(source: source, state: state, mode: .multi(max: nil))
            defer { window.close() }
            let content = try #require(window.contentView)
            await settle(content)

            server.pages = [[1, 2, 3]]
            await source.reload()

            // Item 9 was never loaded, so it stays selected.
            #expect(await settles(content) { state.selection.map(\.id) == [1, 9] })
        }

        @Test func `an item kept by a refresh is deselected once the last page doesn't have it`() async throws {
            let server = SelectionServer(pages: [[1, 2], [3, 4]])
            let source = await server.makeSource()
            await source.next()
            let state = SelectionState(selection: [entry(3), entry(4)])
            let window = makeWindow(source: source, state: state, mode: .multi(max: nil))
            defer { window.close() }
            let content = try #require(window.contentView)
            await settle(content)

            // The loading row is visible, so it loads the last page.
            server.pages = [[1, 2], [3]]
            await source.reload()

            #expect(await settles(content) { state.selection.map(\.id) == [3] })
            #expect(!source.hasNext)
        }

        /// How the app removes an item that the refreshed first page doesn't have.
        private enum Removal: CaseIterable {
            case beforeRefresh
            case afterRefresh
            case removeAll
        }

        @Test(arguments: Removal.allCases)
        private func `items removed explicitly are deselected while more pages are available`(removal: Removal) async throws {
            let server = SelectionServer(pages: [[1, 2], [3, 4]])
            let source = await server.makeSource()
            await source.next()
            let state = SelectionState(selection: [entry(3), entry(4)])
            let window = makeWindow(source: source, state: state, mode: .multi(max: nil))
            defer { window.close() }
            let content = try #require(window.contentView)
            await settle(content)

            server.failsNextPage = true
            switch removal {
                case .beforeRefresh:
                    // The view sees both changes in one update.
                    source.remove(id: 4)
                    await source.reload()
                    #expect(await settles(content) { state.selection.map(\.id) == [3] })
                case .afterRefresh:
                    await source.reload()
                    _ = await settles(content) { source.nextPageError != nil }
                    #expect(state.selection.map(\.id) == [3, 4])
                    source.remove(id: 4)
                    #expect(await settles(content) { state.selection.map(\.id) == [3] })
                case .removeAll:
                    source.removeAll()
                    await source.reload()
                    #expect(await settles(content) { state.selection.isEmpty })
            }
            #expect(source.hasNext)
        }

        @Test func `passing another data source keeps the selection`() async throws {
            let categories = Categories(source: PaginatedList.DataSource(items: [entry(1), entry(2)]))
            let other = PaginatedList.DataSource(items: [entry(2), entry(3)])
            other.remove(id: 2)
            let state = SelectionState(selection: [entry(2)])
            let window = makeWindow(rootView: CategoryPicker(categories: categories, state: state))
            defer { window.close() }
            let content = try #require(window.contentView)
            await settle(content)

            categories.source = other
            await settle(content)

            #expect(state.selection.map(\.id) == [2])
        }

        @Observable @MainActor final class Categories {
            var source: PaginatedList.DataSource<Entry>

            init(source: PaginatedList.DataSource<Entry>) {
                self.source = source
            }
        }

        private struct CategoryPicker: View {
            let categories: Categories
            let state: SelectionState

            var body: some View {
                PaginatedList.Selection(
                    isPresented: .constant(true),
                    selection: Binding(get: { state.selection }, set: { state.selection = $0 }),
                    mode: .multi(max: nil),
                    model: categories.source
                ) { entry in
                    Text(verbatim: entry.title)
                }
            }
        }

        /// Serves pages of entries by ID, which a test can change before it refreshes.
        @MainActor private final class SelectionServer {
            var pages: [[Int]]
            var failsNextPage = false
            private var loadedPages = 0

            init(pages: [[Int]]) {
                self.pages = pages
            }

            func makeSource() async -> PaginatedList.DataSource<Entry> {
                let source = PaginatedList.DataSource<Entry>(items: [])
                await source.configureAndLoad { [self] in
                    loadedPages = 0
                    return page()
                } nextPageLoader: { [self] _ in
                    if failsNextPage {
                        throw URLError(.notConnectedToInternet)
                    }
                    return page()
                }
                return source
            }

            private func page() -> PaginatedList.Results<Entry> {
                let ids = pages[loadedPages]
                loadedPages += 1
                return PaginatedList.Results(next: nil, hasNext: loadedPages < pages.count, results: ids.map { Entry(id: $0, title: "\($0)") })
            }
        }

        private func entry(_ id: Int) -> Entry {
            Entry(id: id, title: "\(id)")
        }

        private func makeWindow(source: PaginatedList.DataSource<Entry>, state: SelectionState, mode: PaginatedList.Selection<Entry, Text, EmptyView, EmptyView>.Mode) -> NSWindow {
            makeWindow(rootView: PaginatedList.Selection(
                isPresented: .constant(true),
                selection: Binding(get: { state.selection }, set: { state.selection = $0 }),
                mode: mode,
                model: source
            ) { entry in
                Text(verbatim: entry.title)
            })
        }

        private func makeWindow(rootView: some View) -> NSWindow {
            _ = NSApplication.shared
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 800), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: rootView)
            window.contentView?.layoutSubtreeIfNeeded()
            return window
        }

        /// Updates the view long enough for its pending changes to apply.
        private func settle(_ content: NSView) async {
            for _ in 0 ..< 20 {
                content.layoutSubtreeIfNeeded()
                try? await Task.sleep(for: .milliseconds(10))
            }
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
