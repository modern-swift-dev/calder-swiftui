#if os(macOS)
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct PaginatedListCancellationHostedTests {
        private struct Entry: Identifiable, Sendable {
            let id: Int
        }

        private enum ListKind: CaseIterable {
            case continuous
            case grouped
            case selection
        }

        /// Loads next pages, and holds the first request, ignoring cancellation, until it is released.
        @MainActor private final class HoldingLoader {
            private(set) var requests = 0
            private(set) var isCancelled = false
            private var held: CheckedContinuation<Void, Never>?

            func load() async -> PaginatedList.Results<Entry> {
                requests += 1
                guard requests == 1 else {
                    return PaginatedList.Results(results: [Entry(id: 2000)])
                }
                await withTaskCancellationHandler {
                    await withCheckedContinuation { held = $0 }
                } onCancel: {
                    Task { @MainActor in
                        isCancelled = true
                    }
                }
                return PaginatedList.Results(results: [Entry(id: 1000)])
            }

            func release() {
                held?.resume()
                held = nil
            }
        }

        @Test(arguments: ListKind.allCases)
        private func `a loading row that returns before its cancelled request ends loads the page`(kind: ListKind) async throws {
            let loader = HoldingLoader()
            let source = PaginatedList.DataSource<Entry>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(next: nil, hasNext: true, results: (0 ..< 60).map { Entry(id: $0) })
            } nextPageLoader: { _ in
                await loader.load()
            }
            let host = ListHost(list(of: source, kind: kind))
            defer { host.close() }

            try #require(await host.settles {
                host.scroll(to: .bottom)
                return loader.requests == 1
            })
            try #require(await host.settles {
                host.scroll(to: .top)
                return loader.isCancelled
            })
            for _ in 0 ..< 3 {
                host.scroll(to: .bottom)
                await host.settle()
            }
            loader.release()
            _ = await host.settles { !source.hasNext }

            #expect(loader.requests == 2)
            #expect(source.items.map(\.id) == Array(0 ..< 60) + [2000])
        }

        @Test func `a visible loading row takes over when another caller's request is cancelled`() async {
            let loader = HoldingLoader()
            let source = PaginatedList.DataSource<Entry>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(next: nil, hasNext: true, results: [Entry(id: 0)])
            } nextPageLoader: { _ in
                await loader.load()
            }
            let otherCaller = Task { await source.next() }
            while loader.requests == 0 {
                await Task.yield()
            }
            let host = ListHost(list(of: source, kind: .continuous))
            defer { host.close() }
            await host.settle()
            #expect(loader.requests == 1)

            otherCaller.cancel()
            loader.release()
            _ = await host.settles { !source.hasNext }

            #expect(loader.requests == 2)
            #expect(source.items.map(\.id) == [0, 2000])
        }

        @Test func `a visible list loads its first page when another caller's request is cancelled`() async {
            let loader = HoldingLoader()
            let source = PaginatedList.DataSource<Entry>(items: [])
            source.removeAll()
            let otherCaller = Task {
                await source.configureAndLoad {
                    await loader.load()
                } nextPageLoader: { _ in
                    PaginatedList.Results(results: [])
                }
            }
            while loader.requests == 0 {
                await Task.yield()
            }
            let host = ListHost(list(of: source, kind: .continuous))
            defer { host.close() }
            await host.settle()
            #expect(loader.requests == 1)

            otherCaller.cancel()
            loader.release()
            _ = await host.settles { !source.items.isEmpty }

            #expect(loader.requests == 2)
            #expect(source.items.map(\.id) == [2000])
        }

        @Test(arguments: ListKind.allCases)
        private func `a page that fills the screen doesn't request the following page`(kind: ListKind) async {
            var requests = 0
            let source = PaginatedList.DataSource<Entry>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(next: nil, hasNext: true, results: [Entry(id: 0)])
            } nextPageLoader: { _ in
                requests += 1
                let firstID = requests * 100
                return PaginatedList.Results(next: nil, hasNext: true, results: (firstID ..< firstID + 60).map { Entry(id: $0) })
            }
            let host = ListHost(list(of: source, kind: kind))
            defer { host.close() }

            _ = await host.settles { source.items.count > 1 }
            await host.settle()

            #expect(requests == 1)
            #expect(source.items.count == 61)
        }

        @ViewBuilder private func list(of source: PaginatedList.DataSource<Entry>, kind: ListKind) -> some View {
            switch kind {
                case .continuous:
                    PaginatedList.Continuous(dataSource: source) { entry in
                        Text(verbatim: "\(entry.wrappedValue.id)")
                    }
                case .grouped:
                    PaginatedList.Grouped(dataSource: source, groupBy: { _ in "All" }, viewFactory: { entry in
                        Text(verbatim: "\(entry.wrappedValue.id)")
                    })
                case .selection:
                    PaginatedList.Selection(
                        isPresented: .constant(true),
                        selection: .constant([]),
                        mode: .multi(max: nil),
                        model: source
                    ) { entry in
                        Text(verbatim: "\(entry.id)")
                    }
            }
        }
    }
#endif
