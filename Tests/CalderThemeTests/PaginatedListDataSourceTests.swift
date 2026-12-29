#if canImport(SwiftUI)
    import CalderTheme
    import Foundation
    import Testing

    @MainActor struct PaginatedListDataSourceTests {

        @Test func `init items count state and is last overloads`() {
            let source = PaginatedList.DataSource(items: [
                item(1),
                item(2)
            ])

            #expect(ids(source) == [1, 2])
            #expect(source.count == 2)
            expectDisplaying(source.state)
            #expect(source.isLast(item(2)))
            #expect(source.isLast(2))
            #expect(!source.isLast(item(1)))
            #expect(!source.isLast(1))
        }

        @Test func `empty initial items start in the empty state`() {
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])

            #expect(source.items.isEmpty)
            expectEmpty(source.state)
        }

        @Test func `count reports the server total from the latest page that includes one`() async throws {
            let nextURL = try #require(URL(string: "https://example.com/next"))
            let recorder = PageRecorder()
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(count: 10, next: nextURL, hasNext: true, results: [item(1)])
            } nextPageLoader: { _ in
                recorder.nextPageLoads += 1
                if recorder.nextPageLoads == 1 {
                    return PaginatedList.Results(count: 12, next: nextURL, hasNext: true, results: [item(2)])
                }
                return PaginatedList.Results(count: nil, next: nil, hasNext: false, results: [item(3)])
            }
            #expect(source.count == 10)

            await source.next()
            #expect(source.count == 12)

            await source.next()
            #expect(source.count == 12)

            source.remove(id: 1)
            source.upsert(item(4))
            #expect(source.count == 12)

            source.replaceAll(PaginatedList.Results(count: 30, next: nextURL, hasNext: true, results: [item(5)]))
            #expect(source.count == 30)

            source.replaceAll(values: [item(6), item(7)])
            #expect(source.count == 2)
        }

        @Test func `remove by item and id updates items and state`() {
            let source = PaginatedList.DataSource(items: [
                item(1),
                item(2),
                item(3)
            ])

            source.remove(item(2))
            #expect(ids(source) == [1, 3])
            expectDisplaying(source.state)

            source.remove(id: 1)
            #expect(ids(source) == [3])
            expectDisplaying(source.state)

            source.remove(id: 3)
            #expect(source.items.isEmpty)
            expectEmpty(source.state)
        }

        @Test func `empty items with a next page are not the empty state`() async throws {
            let nextURL = try #require(URL(string: "https://example.com/next"))
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(next: nextURL, hasNext: true, results: [item(1)])
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [item(2)])
            }

            source.remove(id: 1)
            #expect(source.items.isEmpty)
            expectDisplaying(source.state)

            source.replaceAll(PaginatedList.Results(next: nextURL, hasNext: true, results: []))
            expectDisplaying(source.state)

            await source.next()
            #expect(ids(source) == [2])
            source.remove(id: 2)
            expectEmpty(source.state)
        }

        @Test func `upsert appends prepends and updates existing item`() {
            let source = PaginatedList.DataSource(items: [
                item(2)
            ])

            source.upsert(item(3))
            source.upsert(item(1), append: false)
            source.upsert(item(2, title: "two updated"))

            #expect(ids(source) == [1, 2, 3])
            #expect(source.items[1].title == "two updated")
            expectDisplaying(source.state)
        }

        @Test func `append after item and id insert after match and ignore missing id`() {
            let source = PaginatedList.DataSource(items: [
                item(1),
                item(3)
            ])

            source.append(item: item(2), after: item(1))
            source.append(item: item(4), after: 3)
            source.append(item: item(99), after: 404)

            #expect(ids(source) == [1, 2, 3, 4])
            expectDisplaying(source.state)
        }

        @Test func `append after moves an existing item instead of duplicating it`() {
            let source = PaginatedList.DataSource(items: [
                item(1),
                item(2),
                item(3)
            ])

            source.append(item: item(1, title: "one moved"), after: 3)
            #expect(ids(source) == [2, 3, 1])
            #expect(source.items[2].title == "one moved")

            source.append(item: item(2, title: "two moved"), after: item(3))
            #expect(ids(source) == [3, 2, 1])
            #expect(source.items[1].title == "two moved")

            source.append(item: item(3, title: "three updated"), after: 3)
            #expect(ids(source) == [3, 2, 1])
            #expect(source.items[0].title == "three updated")
            expectDisplaying(source.state)
        }

        @Test func `append all replace all and remove all update items and state`() {
            let source = PaginatedList.DataSource(items: [
                item(1)
            ])

            source.appendAll(PaginatedList.Results(results: [
                item(2),
                item(1, title: "one updated")
            ]))
            #expect(ids(source) == [1, 2])
            #expect(source.items[0].title == "one updated")
            expectDisplaying(source.state)

            source.replaceAll(PaginatedList.Results(results: [
                item(3),
                item(4)
            ]))
            #expect(ids(source) == [3, 4])
            expectDisplaying(source.state)

            source.removeAll()
            #expect(source.items.isEmpty)
            #expect(!source.hasNext)
            expectEmpty(source.state)
        }

        @Test func `pages with repeated ids keep the first position and the last value`() {
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])

            source.replaceAll(values: [item(1, title: "old"), item(2), item(1, title: "new")])
            #expect(ids(source) == [1, 2])
            #expect(source.items.first?.title == "new")

            source.appendAll(PaginatedList.Results(results: [item(3, title: "old"), item(2, title: "updated"), item(3, title: "new")]))
            #expect(ids(source) == [1, 2, 3])
            #expect(source.items.map(\.title) == ["new", "updated", "new"])
        }

        @Test func `configure and load reload and load success`() async {
            let loader = FirstPageLoader()
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])

            await source.configureAndLoad {
                await loader.next()
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [item(9)])
            }

            #expect(await loader.loadCount() == 1)
            #expect(ids(source) == [1, 2])
            #expect(source.count == 10)
            #expect(source.hasNext)
            expectDisplaying(source.state)

            await source.reload()

            #expect(await loader.loadCount() == 2)
            #expect(ids(source) == [3])
            #expect(source.count == 11)
            #expect(!source.hasNext)
            expectDisplaying(source.state)

            await source.load()

            #expect(await loader.loadCount() == 2)
            #expect(ids(source) == [3])
        }

        @Test func `next success and no next paths`() async throws {
            let nextURL = try #require(URL(string: "https://example.com/next"))
            let success = PaginatedList.DataSource<PaginatedListTestItem>(items: [])

            await success.configureAndLoad {
                PaginatedList.Results(count: 2, next: nextURL, hasNext: true, results: [item(1)])
            } nextPageLoader: { _ in
                PaginatedList.Results(count: 2, next: nil, hasNext: false, results: [item(2)])
            }

            #expect(success.hasNext)
            await success.next()
            #expect(ids(success) == [1, 2])
            #expect(!success.hasNext)
            expectDisplaying(success.state)

            let noNext = PaginatedList.DataSource(items: [
                item(1)
            ])
            await noNext.next()
            #expect(ids(noNext) == [1])
            #expect(!noNext.hasNext)
            expectDisplaying(noNext.state)
        }

        @Test func `next page failure keeps loaded items and cursor`() async throws {
            let nextURL = try #require(URL(string: "https://example.com/page-2"))
            let recorder = PageRecorder()
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                recorder.firstPageLoads += 1
                return PaginatedList.Results(count: 3, next: nextURL, hasNext: true, results: [item(1)])
            } nextPageLoader: { page in
                recorder.requestedCursors.append(page.next)
                throw PaginatedListDataSourceTestError.failed
            }

            await source.next()
            #expect(ids(source) == [1])
            #expect(source.hasNext)
            expectDisplaying(source.state)

            await source.load()
            #expect(recorder.firstPageLoads == 1)
            #expect(ids(source) == [1])

            await source.next()
            #expect(recorder.requestedCursors == [nextURL, nextURL])
        }

        @Test func `next page error is exposed until a retry loads the failed page`() async throws {
            let nextURL = try #require(URL(string: "https://example.com/page-2"))
            let recorder = PageRecorder()
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(count: 2, next: nextURL, hasNext: true, results: [item(1)])
            } nextPageLoader: { page in
                recorder.requestedCursors.append(page.next)
                if recorder.requestedCursors.count == 1 {
                    throw PaginatedListDataSourceTestError.failed
                }
                return PaginatedList.Results(count: 2, next: nil, hasNext: false, results: [item(2)])
            }
            #expect(source.nextPageError == nil)

            await source.next()
            #expect(source.nextPageError is PaginatedListDataSourceTestError)

            await source.next()
            #expect(source.nextPageError == nil)
            #expect(recorder.requestedCursors == [nextURL, nextURL])
            #expect(ids(source) == [1, 2])
        }

        @Test func `reloading clears the next page error`() async throws {
            let nextURL = try #require(URL(string: "https://example.com/page-2"))
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(count: 2, next: nextURL, hasNext: true, results: [item(1)])
            } nextPageLoader: { _ in
                throw PaginatedListDataSourceTestError.failed
            }
            await source.next()
            #expect(source.nextPageError != nil)

            await source.reload()
            #expect(source.nextPageError == nil)
        }

        @Test func `first load error clears the count and sets an error state with the message`() async {
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])

            await source.configureAndLoad {
                throw PaginatedListDataSourceTestError.failed
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [item(2)])
            }

            #expect(source.items.isEmpty)
            #expect(source.count == nil)
            #expect(!source.hasNext)
            #expect(source.refreshError == nil)
            guard case let .error(message, _) = source.state else {
                Issue.record("Expected .error, got \(source.state)")
                return
            }
            #expect(message == PaginatedListDataSourceTestError.failed.localizedDescription)
        }

        @Test func `reload keeps replaced items in a data source created from items`() async {
            let source = PaginatedList.DataSource(items: [item(1), item(2)])
            source.replaceAll(values: [item(3)])

            await source.reload()

            #expect(ids(source) == [3])
            #expect(source.count == 1)
            expectDisplaying(source.state)
        }

        @Test func `reload leaves an in-memory data source unchanged`() async {
            let source = PaginatedList.DataSource(items: [item(1), item(2)])
            source.removeAll()

            await source.reload()
            startReload(source)
            await Task.yield()

            #expect(source.items.isEmpty)
            #expect(source.count == nil)
            #expect(!source.hasNext)
            #expect(source.refreshError == nil)
            #expect(source.nextPageError == nil)
            expectEmpty(source.state)
        }

        @Test func `load does not restore the initial items of an in-memory data source`() async {
            let source = PaginatedList.DataSource(items: [item(1)])
            source.removeAll()

            await source.load()

            #expect(source.items.isEmpty)
            expectEmpty(source.state)
        }

        @Test func `reload after configure and load still loads pages`() async {
            let loader = FirstPageLoader()
            let source = PaginatedList.DataSource(items: [item(7)])
            await source.configureAndLoad {
                await loader.next()
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }
            source.replaceAll(values: [item(8)])

            await source.reload()

            #expect(await loader.loadCount() == 2)
            #expect(ids(source) == [3])
        }

        @Test func `the paginated list namespace is not a class`() {
            let namespace: Any.Type = PaginatedList.self
            #expect(!(namespace is AnyClass))
        }

        @Test func `synchronous reload returns a task that can be awaited`() async {
            let loader = FirstPageLoader()
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                await loader.next()
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }

            await startReload(source).value

            #expect(await loader.loadCount() == 2)
            #expect(ids(source) == [3])
        }

        @Test func `cancelling the task of a synchronous reload stops the reload`() async {
            let loader = FirstPageLoader()
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                await loader.next()
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }

            let task = startReload(source)
            task.cancel()
            await task.value

            #expect(await loader.loadCount() == 1)
            #expect(ids(source) == [1, 2])
            expectDisplaying(source.state)
        }

        @Test(arguments: [45, nil]) func `a last page without a total keeps the count`(total: Int?) async {
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                PaginatedList.Results(count: total, next: nil, hasNext: true, results: (0 ..< 40).map { item($0) })
            } nextPageLoader: { _ in
                PaginatedList.Results(results: (40 ..< 45).map { item($0) })
            }

            await source.next()

            #expect(source.items.count == 45)
            #expect(source.count == total)
        }

        @Test func `initial items and replaced values merge repeated ids the same way`() {
            let values = [item(1, title: "old"), item(2), item(1, title: "new")]
            let initial = PaginatedList.DataSource(items: values)
            let replaced = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            replaced.replaceAll(values: values)

            for source in [initial, replaced] {
                #expect(ids(source) == [1, 2])
                #expect(source.items.map(\.title) == ["new", "2"])
                #expect(source.count == 2)
                source.remove(id: 1)
                #expect(ids(source) == [2])
            }
        }

        @Test func `edits that change nothing keep an error state`() async {
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                throw PaginatedListDataSourceTestError.failed
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }

            changeNothing(in: source)

            guard case .error = source.state else {
                Issue.record("Expected .error, got \(source.state)")
                return
            }
        }

        @Test func `the state stays loading while no items are loaded`() async {
            let source = PaginatedList.DataSource<PaginatedListTestItem>(items: [])
            await source.configureAndLoad {
                changeNothing(in: source)
                expectLoading(source.state)

                source.upsert(item(7))
                expectDisplaying(source.state)
                source.remove(id: 7)
                expectLoading(source.state)

                return PaginatedList.Results(results: [item(1)])
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }

            #expect(ids(source) == [1])
            expectDisplaying(source.state)
        }

        @Test func `removing the last item during a refresh keeps the list displayed`() async {
            let source = PaginatedList.DataSource(items: [item(1)])
            await source.configureAndLoad {
                source.remove(id: 1)
                expectDisplaying(source.state)
                return PaginatedList.Results(results: [])
            } nextPageLoader: { _ in
                PaginatedList.Results(results: [])
            }

            expectEmpty(source.state)
        }

        /// Makes every kind of edit that has no effect on a data source without items.
        private func changeNothing(in source: PaginatedList.DataSource<PaginatedListTestItem>) {
            source.remove(id: 99)
            source.remove(item(99))
            source.append(item: item(98), after: 99)
            source.appendAll(PaginatedList.Results(results: []))
        }

        /// Calls the synchronous `reload()` overload.
        @discardableResult
        private func startReload(_ source: PaginatedList.DataSource<PaginatedListTestItem>) -> Task<Void, Never> {
            source.reload()
        }

        private func item(_ id: Int, title: String? = nil) -> PaginatedListTestItem {
            PaginatedListTestItem(id: id, title: title ?? "\(id)")
        }

        private func ids(_ source: PaginatedList.DataSource<PaginatedListTestItem>) -> [Int] {
            source.items.map(\.id)
        }

        private func expectDisplaying(_ state: GenericState) {
            switch state {
                case .displaying:
                    break
                default:
                    Issue.record("Expected .displaying, got \(state)")
            }
        }

        private func expectLoading(_ state: GenericState) {
            switch state {
                case .loading:
                    break
                default:
                    Issue.record("Expected .loading, got \(state)")
            }
        }

        private func expectEmpty(_ state: GenericState) {
            switch state {
                case .empty:
                    break
                default:
                    Issue.record("Expected .empty, got \(state)")
            }
        }
    }

    private struct PaginatedListTestItem: Codable, Identifiable, Sendable {
        let id: Int
        let title: String
    }

    private enum PaginatedListDataSourceTestError: Error {
        case failed
    }

    @MainActor private final class PageRecorder {
        var firstPageLoads = 0
        var nextPageLoads = 0
        var requestedCursors: [URL?] = []
    }

    private actor FirstPageLoader {
        private var loads = 0

        func next() -> PaginatedList.Results<PaginatedListTestItem> {
            loads += 1

            if loads == 1 {
                return PaginatedList.Results(
                    count: 10,
                    next: URL(string: "https://example.com/next"),
                    hasNext: true,
                    results: [
                        PaginatedListTestItem(id: 1, title: "1"),
                        PaginatedListTestItem(id: 2, title: "2")
                    ]
                )
            }

            return PaginatedList.Results(
                count: 11,
                next: nil,
                hasNext: false,
                results: [
                    PaginatedListTestItem(id: 3, title: "3")
                ]
            )
        }

        func loadCount() -> Int {
            loads
        }
    }
#endif
