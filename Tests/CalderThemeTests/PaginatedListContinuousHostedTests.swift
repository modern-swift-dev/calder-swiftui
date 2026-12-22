#if os(macOS)
    import AppKit
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct PaginatedListContinuousHostedTests {
        private struct Entry: Identifiable, Codable, Sendable {
            let id: Int
        }

        private enum ListKind: CaseIterable {
            case continuous
            case selection
        }

        @MainActor private final class PageServer {
            var requests = 0
            var firstPageLoads = 0
            private let pages: [[Entry]]

            init(pages: [[Entry]]) {
                self.pages = pages
            }

            func page(_ index: Int) -> PaginatedList.Results<Entry> {
                PaginatedList.Results(next: nil, hasNext: index < pages.count - 1, results: pages[index])
            }
        }

        @Test(arguments: ListKind.allCases)
        private func `next pages load page after page`(kind: ListKind) async throws {
            let server = PageServer(pages: [[Entry(id: 1)], [Entry(id: 2)], [Entry(id: 3)]])
            let source = try await loadUntilLastPage(from: server, in: kind)

            #expect(!source.hasNext)
            #expect(server.requests == 2)
            #expect(source.items.map(\.id) == [1, 2, 3])
        }

        @Test(arguments: ListKind.allCases)
        private func `next pages load after pages that add no new items`(kind: ListKind) async throws {
            let server = PageServer(pages: [
                [Entry(id: 1), Entry(id: 2)],
                [],
                [Entry(id: 2)],
                [Entry(id: 3)]
            ])
            let source = try await loadUntilLastPage(from: server, in: kind)

            #expect(!source.hasNext)
            #expect(server.requests == 3)
            #expect(source.items.map(\.id) == [1, 2, 3])
        }

        @Test(arguments: ListKind.allCases)
        private func `an empty first page with a next page requests it`(kind: ListKind) async throws {
            let server = PageServer(pages: [[], [Entry(id: 1)]])
            let source = try await loadUntilLastPage(from: server, in: kind)

            #expect(!source.hasNext)
            #expect(server.requests == 1)
            #expect(source.items.map(\.id) == [1])
        }

        @Test func `a state view shows the list and loads the next page after an empty first page`() async throws {
            let server = PageServer(pages: [[], [Entry(id: 1)]])
            let source = PaginatedList.DataSource<Entry>(items: [])
            await source.configureAndLoad {
                server.page(0)
            } nextPageLoader: { _ in
                server.requests += 1
                return server.page(server.requests)
            }

            let window = makeWindow(rootView: StateList(source: source))
            defer { window.close() }
            let content = try #require(window.contentView)
            _ = await settles(content) { !source.hasNext }

            #expect(server.requests == 1)
            #expect(source.items.map(\.id) == [1])
        }

        @Test(arguments: ListKind.allCases)
        private func `the list loads a missing first page below a header taller than the window`(kind: ListKind) async throws {
            let server = PageServer(pages: [[Entry(id: 1)]])
            let source = PaginatedList.DataSource<Entry>(items: [])
            await source.configureAndLoad {
                server.firstPageLoads += 1
                return server.page(0)
            } nextPageLoader: { _ in
                server.page(0)
            }
            source.removeAll()
            #expect(server.firstPageLoads == 1)

            let window = switch kind {
                case .continuous:
                    makeWindow(rootView: PaginatedList.Continuous(dataSource: source) { entry in
                        Text(verbatim: "\(entry.wrappedValue.id)")
                    } header: {
                        TallHeader()
                    })
                case .selection:
                    makeWindow(rootView: PaginatedList.Selection(
                        isPresented: .constant(true),
                        selection: .constant([]),
                        mode: .single,
                        model: source
                    ) { entry in
                        Text(verbatim: "\(entry.id)")
                    } header: {
                        TallHeader()
                    })
            }
            defer { window.close() }
            let content = try #require(window.contentView)
            _ = await settles(content) { server.firstPageLoads == 2 }

            #expect(server.firstPageLoads == 2)
            #expect(source.items.map(\.id) == [1])
        }

        /// How the test replaces the first page while a next page is loading.
        private enum FirstPageReplacement: CaseIterable {
            case reload
            case replaceAll
        }

        @Test(arguments: FirstPageReplacement.allCases)
        private func `the list requests the next page again when a cached first page discards it`(replacement: FirstPageReplacement) async throws {
            let server = PageServer(pages: [[Entry(id: 1)], [Entry(id: 2)]])
            var discarded: CheckedContinuation<Void, Never>?
            let source = PaginatedList.DataSource<Entry>(items: [])
            await source.configureAndLoad {
                server.page(0)
            } nextPageLoader: { _ in
                server.requests += 1
                if server.requests == 1 {
                    await withCheckedContinuation { discarded = $0 }
                }
                return server.page(1)
            }

            let window = makeWindow(rootView: PaginatedList.Continuous(dataSource: source) { entry in
                Text(verbatim: "\(entry.wrappedValue.id)")
            })
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { discarded != nil })

            // The first page is ready at once, so the loading row never leaves the list.
            switch replacement {
                case .reload:
                    await source.reload()
                case .replaceAll:
                    source.replaceAll(server.page(0))
            }
            discarded?.resume()
            _ = await settles(content) { !source.hasNext }

            #expect(server.requests == 2)
            #expect(source.items.map(\.id) == [1, 2])
        }

        /// A header of 100 rows, 4000 points tall, which pushes the end of the list off screen.
        private struct TallHeader: View {
            var body: some View {
                ForEach(0 ..< 100, id: \.self) { _ in
                    Color.clear.frame(height: 40)
                }
            }
        }

        private struct StateList: View {
            let source: PaginatedList.DataSource<Entry>

            var body: some View {
                GenericStateView(state: source.state) {
                    PaginatedList.Continuous(dataSource: source) { entry in
                        Text(verbatim: "\(entry.wrappedValue.id)")
                    }
                }
            }
        }

        private func loadUntilLastPage(from server: PageServer, in kind: ListKind) async throws -> PaginatedList.DataSource<Entry> {
            let source = PaginatedList.DataSource<Entry>(items: [])
            await source.configureAndLoad {
                server.page(0)
            } nextPageLoader: { _ in
                server.requests += 1
                return server.page(server.requests)
            }

            let window = switch kind {
                case .continuous:
                    makeWindow(rootView: PaginatedList.Continuous(dataSource: source) { entry in
                        Text(verbatim: "\(entry.wrappedValue.id)")
                    })
                case .selection:
                    makeWindow(rootView: PaginatedList.Selection(
                        isPresented: .constant(true),
                        selection: .constant([]),
                        mode: .multi(max: nil),
                        model: source
                    ) { entry in
                        Text(verbatim: "\(entry.id)")
                    })
            }
            defer { window.close() }
            let content = try #require(window.contentView)
            _ = await settles(content) { !source.hasNext }
            return source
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
            for _ in 0 ..< 300 {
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
