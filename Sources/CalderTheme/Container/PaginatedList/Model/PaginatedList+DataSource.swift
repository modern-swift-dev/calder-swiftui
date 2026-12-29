#if canImport(SwiftUI)
    import Collections
    import Combine
    import Foundation
    import Observation
    import os
    import SwiftUI

    public extension PaginatedList {

        /// Loads and stores paginated data for the UI on the main actor.
        ///
        /// Reloading or clearing the source invalidates outstanding requests. Results
        /// from those requests cannot change the current items or loading state.
        @MainActor @Observable class DataSource<DataType: Identifiable & Sendable> {

            /// A unique identifier for debugging purposes.
            let debugId: UUID = .init()

            /// The current state of the data source, indicating whether it's pristine, loading, displaying, or in an error state.
            ///
            /// When the state changes, a debug log message is emitted.
            public private(set) var state: GenericState = .pristine() {
                didSet {
                    os_log(
                        "ListDataSource<%{public}@>#%{public}@ changed to %{private}@ (count=%ld)",
                        log: .default,
                        type: .debug,
                        String(describing: DataType.self), debugId.uuidString, String(describing: state), items.count
                    )
                }
            }

            /// The total number of items reported by the server, if known.
            ///
            /// This is the `count` of the most recently loaded page that includes one, so it can
            /// exceed the number of loaded items. Loading or replacing the first page sets it from
            /// that page, and replacing with values or initializing with items sets it to their
            /// number, counting a repeated ID once. A next page created with
            /// ``PaginatedList/Results/init(results:)`` has no total and doesn't change it. Local edits such as ``remove(_:)``, ``upsert(_:append:computeState:)``, and
            /// `append(item:after:)` don't change it; use `items.count` for the
            /// number of loaded items.
            public private(set) var count: Int?
            /// The array of currently loaded data items.
            public internal(set) var items: [DataType] {
                didSet {
                    itemsRevision &+= 1
                }
            }

            /// A value that changes whenever `items` changes, including value changes that keep every ID.
            private(set) var itemsRevision = 0

            /// The IDs of items that are gone: removed explicitly, or missing after a refresh although
            /// every page is loaded. An ID leaves the set when an item with that ID is loaded again.
            private(set) var removedIDs: Set<DataType.ID> = []

            /// The IDs of items that a new first page replaced and that no page has had since. They can
            /// still be on a page that isn't loaded, so they aren't removed until the last page is loaded.
            private var missingIDs: Set<DataType.ID> = []

            /// The error from the most recent failed next-page request, if any.
            ///
            /// A failure keeps the loaded items and the current page, so calling ``next()``
            /// requests the failed page again. The error is cleared when a next-page request
            /// starts, and when the source reloads or is cleared. Cancelling the task that called
            /// ``next()`` does not set it. A `CancellationError` that the loader throws while that task
            /// isn't cancelled, for example because a shared task was cancelled, does.
            public private(set) var nextPageError: any Error?

            /// The error from the most recent failed refresh, if any.
            ///
            /// A refresh is a first-page load, such as ``reload()->_``, that starts while ``state`` is
            /// `.displaying`. The items stay visible and ``state`` stays `.displaying` while it loads.
            /// When it fails, the source keeps the items, count, and page, so pagination continues,
            /// and stores the error here. The error is cleared when a reload starts, and when the
            /// source is replaced or cleared. Cancellation does not set it. A failed first load in any
            /// other state sets ``state`` to `.error` with the error's description instead.
            public private(set) var refreshError: any Error?

            /// A value that changes whenever a list must request the next page again: after each loaded
            /// next page, when a reload, replacement, or clear discards a request in flight, and when a
            /// request ends cancelled after another ``next()`` call was ignored because of it.
            private(set) var nextPageTrigger = 0

            /// A value that changes when a list must request a missing first page again: when a request
            /// ends cancelled after a ``load()`` call was ignored because of it.
            private(set) var firstPageTrigger = 0

            /// The most recently loaded page of data.
            private var currentPage: Results<DataType>?
            /// The ID of the current data loading request, used to cancel outdated requests.
            private var currentRequestId: UUID = .init()
            private var isLoadingFirstPage = false
            private var isLoadingNextPage = false
            /// Whether a ``load()`` call was ignored because of the active first-page request.
            private var hasIgnoredLoad = false
            /// Whether a ``next()`` call was ignored because of the active next-page request.
            private var hasIgnoredNext = false
            /// The page and state to restore if the active first-page request is cancelled.
            ///
            /// Captured when a first-page request starts while no other first-page request is
            /// pending, so cancelling a reload that superseded another restores the state from
            /// before both.
            private var cancellationRestorePoint: (page: Results<DataType>?, state: GenericState)?

            /// A closure responsible for loading the first page of data, or `nil` for a data source
            /// created from in-memory items that hasn't been configured with page loaders.
            private var firstPageLoader: (@MainActor @Sendable () async throws -> Results<DataType>)?

            /// The next-page loader configured with `firstPageLoader`. It becomes `nextPageLoader` once
            /// that loader's first page is accepted.
            private var configuredNextPageLoader: @MainActor @Sendable (Results<DataType>) async throws -> Results<DataType> = { _ in
                Results<DataType>(results: [])
            }

            /// The loader of the pages after the current page. It stays with that page when a new
            /// configuration fails or is cancelled, so a cursor never reaches another query's loader.
            private var nextPageLoader: @MainActor @Sendable (Results<DataType>) async throws -> Results<DataType> = { _ in
                Results<DataType>(results: [])
            }

            /// Initializes a new `DataSource` with a given array of items.
            ///
            /// The initial state is `.empty` when `items` is empty and `.displaying` otherwise.
            /// Items with a repeated ID are merged, as in ``replaceAll(values:)``.
            /// The source has no next page and no page loaders: ``reload()->_``, `reload() async`, and
            /// ``load()`` return immediately and change nothing, so items set with methods such as
            /// ``replaceAll(values:)`` stay in place. Call
            /// ``configureAndLoadIfNeeded(firstPageLoader:nextPageLoader:)`` or
            /// ``configureAndLoad(firstPageLoader:nextPageLoader:)`` to load pages instead.
            /// - Parameter items: The initial array of data items.
            public init(
                items: [DataType]
            ) {
                let items = Self.upserting(items, into: [])
                self.items = items
                state = items.isEmpty ? .empty() : .displaying
                count = items.count
            }

            /// Configures the data source with custom page loading closures and initiates a reload.
            ///
            /// `nextPageLoader` takes over once the first page from `firstPageLoader` is loaded. If that
            /// load fails or is cancelled while items are displayed, the items stay and ``next()``
            /// continues with their own loader. ``reload()->_`` then tries the new loaders again.
            ///
            /// - Parameters:
            ///   - firstPageLoader: A closure to load the initial page of data.
            ///   - nextPageLoader: A closure to load subsequent pages of data, taking the previous page as input.
            public func configureAndLoad(
                firstPageLoader: @MainActor @Sendable @escaping () async throws -> Results<DataType>,
                nextPageLoader: @MainActor @Sendable @escaping (Results<DataType>) async throws -> Results<DataType>
            ) async {
                guard !Task.isCancelled else {
                    return
                }
                configure(firstPageLoader: firstPageLoader, nextPageLoader: nextPageLoader)
                await reload()
            }

            /// Configures the data source with custom page loading closures and loads the first page
            /// only if the source has no page.
            ///
            /// Call this from a view's `task`, which SwiftUI runs again when someone navigates back to
            /// the view: the loaded pages stay and no request is sent. ``next()`` continues with the
            /// loader the pages came from, and the new loaders take over at the next reload. Use
            /// ``configureAndLoad(firstPageLoader:nextPageLoader:)`` to replace the pages, for example
            /// after a filter change.
            ///
            /// The first page loads, replacing any outstanding request, when no page was loaded yet, when
            /// the first load failed or was cancelled, and after ``removeAll()``. A page set with
            /// `replaceAll(_:)` or ``replaceAll(values:)`` counts as loaded, but the items passed to
            /// ``init(items:)`` don't. If the calling task is cancelled, nothing changes.
            /// - Parameters:
            ///   - firstPageLoader: A closure to load the initial page of data.
            ///   - nextPageLoader: A closure to load subsequent pages of data, taking the previous page as input.
            public func configureAndLoadIfNeeded(
                firstPageLoader: @MainActor @Sendable @escaping () async throws -> Results<DataType>,
                nextPageLoader: @MainActor @Sendable @escaping (Results<DataType>) async throws -> Results<DataType>
            ) async {
                guard !Task.isCancelled else {
                    return
                }
                configure(firstPageLoader: firstPageLoader, nextPageLoader: nextPageLoader)
                // While a refresh loads, the displayed page is in the restore point.
                guard currentPage == nil, cancellationRestorePoint?.page == nil else {
                    return
                }
                await reload()
            }

            private func configure(
                firstPageLoader: @MainActor @Sendable @escaping () async throws -> Results<DataType>,
                nextPageLoader: @MainActor @Sendable @escaping (Results<DataType>) async throws -> Results<DataType>
            ) {
                if self.firstPageLoader == nil {
                    // A page set before the first configuration has no loader of its own.
                    self.nextPageLoader = nextPageLoader
                }
                self.firstPageLoader = firstPageLoader
                configuredNextPageLoader = nextPageLoader
            }

            /// Checks if a given item ID corresponds to the last item currently loaded in the data source.
            /// - Parameter id: The ID of the item to check.
            /// - Returns: `true` if the item is the last one, `false` otherwise.
            public func isLast(_ id: DataType.ID) -> Bool {
                items.last?.id == id
            }

            /// Removes a specific item from the data source.
            /// After removal, the view state is recalculated. The items and state don't change when no loaded item
            /// has its ID, but a ``PaginatedList/Selection`` deselects it.
            /// - Parameter item: The item to remove.
            public func remove(_ item: DataType) {
                remove(id: item.id)
            }

            /// Removes an item from the data source by its ID.
            /// After removal, the view state is recalculated. The items and state don't change when no loaded item
            /// has the ID, but a ``PaginatedList/Selection`` deselects it.
            /// - Parameter id: The ID of the item to remove.
            public func remove(id: DataType.ID) {
                missingIDs.remove(id)
                removedIDs.insert(id)
                guard let index = items.firstIndex(where: { $0.id == id }) else {
                    return
                }
                items.remove(at: index)
                calculateViewStateAfterRemoval()
            }

            /// Inserts or updates an item in the data source.
            ///
            /// If an item with the same ID already exists, it is updated; otherwise, it is appended or inserted.
            /// - Parameters:
            ///   - item: The item to upsert.
            ///   - append: If `true`, the item is appended if it doesn't exist. If `false`, it's inserted at the beginning. Defaults to `true`.
            ///   - computeState: If `true`, the view state is recalculated after the operation. Defaults to `true`.
            public func upsert(_ item: DataType, append: Bool = true, computeState: Bool = true) {
                missingIDs.remove(item.id)
                removedIDs.remove(item.id)
                if let index = items.firstIndex(where: { $0.id == item.id }) {
                    items[index] = item
                } else if append {
                    items.append(item)
                } else {
                    items.insert(item, at: 0)
                }

                if computeState {
                    calculateViewState()
                }
            }

            /// Inserts an item after a specified existing item.
            ///
            /// If an item with the same ID is already loaded, it is moved after `after` and updated
            /// rather than duplicated. If `item` has the same ID as `after`, it is updated in place.
            /// Nothing changes when `after` is not loaded.
            /// - Parameters:
            ///   - item: The item to insert, move, or update.
            ///   - after: The existing item after which `item` is placed.
            public func append(item: DataType, after: DataType) {
                append(item: item, after: after.id)
            }

            /// Inserts an item after an item identified by its ID.
            ///
            /// If an item with the same ID is already loaded, it is moved after the item identified by
            /// `id` and updated rather than duplicated. If `item` has the ID `id`, it is updated in place.
            /// Nothing changes when no loaded item has the ID `id`.
            /// - Parameters:
            ///   - item: The item to insert, move, or update.
            ///   - id: The ID of the existing item after which `item` is placed.
            public func append(item: DataType, after id: DataType.ID) {
                guard items.contains(where: { $0.id == id }) else {
                    return
                }
                if item.id == id {
                    upsert(item)
                    return
                }
                missingIDs.remove(item.id)
                removedIDs.remove(item.id)
                items.removeAll { $0.id == item.id }
                if let index = items.firstIndex(where: { $0.id == id }) {
                    items.insert(item, at: items.index(after: index))
                }
                calculateViewState()
            }

            /// Appends all items from a `Results` page to the current list of items.
            /// After appending, the view state is recalculated. Nothing changes when the page is empty.
            /// - Parameter page: The `Results` page containing items to append.
            public func appendAll(_ page: Results<DataType>) {
                guard !page.results.isEmpty else {
                    return
                }
                append(page.results)
            }

            /// Adds the items of a page, which can be empty, and updates everything that depends on them.
            private func append(_ results: [DataType]) {
                // An assignment counts as a change of the items, even without new ones.
                if !results.isEmpty {
                    items = Self.upserting(results, into: items)
                }
                updateRemovedIDs()
                calculateViewState()
            }

            /// Replaces all existing items with the items from a `Results` page.
            ///
            /// Outstanding page requests are invalidated, so their results are discarded.
            /// The page becomes the current page, and ``next()`` continues from it with the most
            /// recently configured next-page loader.
            /// - Parameter page: The `Results` page containing items to replace all current items.
            public func replaceAll(_ page: Results<DataType>) {
                invalidateRequests()
                cancellationRestorePoint = nil
                currentPage = page
                nextPageLoader = configuredNextPageLoader
                count = page.count
                setItems(page.results)
            }

            /// Replaces all existing items with a new array of values.
            ///
            /// Outstanding page requests are invalidated, so their results are discarded.
            /// The values form a final page, so there is no next page to load.
            /// - Parameter values: The new array of items to replace all current items.
            public func replaceAll(values: [DataType]) {
                replaceAll(Results(results: values))
                count = items.count
            }

            private func setItems(_ values: [DataType]) {
                missingIDs.formUnion(items.map(\.id))
                items = Self.upserting(values, into: [])
                updateRemovedIDs()
                calculateViewState()
            }

            /// Settles which items are gone after a page was loaded or replaced.
            private func updateRemovedIDs() {
                let loadedIDs = items.map(\.id)
                missingIDs.subtract(loadedIDs)
                removedIDs.subtract(loadedIDs)
                if !hasNext {
                    removedIDs.formUnion(missingIDs)
                    missingIDs = []
                }
            }

            /// Updates the items that `values` replace by ID and appends the others, in linear time.
            private static func upserting(_ values: [DataType], into items: [DataType]) -> [DataType] {
                var result = items
                var indexes = Dictionary(zip(items.map(\.id), items.indices)) { first, _ in first }
                for value in values {
                    if let index = indexes[value.id] {
                        result[index] = value
                    } else {
                        indexes[value.id] = result.endIndex
                        result.append(value)
                    }
                }
                return result
            }

            /// Clears the items and count, invalidating outstanding page requests.
            public func removeAll() {
                invalidateRequests()
                cancellationRestorePoint = nil
                currentPage = nil
                count = nil
                removedIDs.formUnion(missingIDs)
                removedIDs.formUnion(items.map(\.id))
                missingIDs = []
                items = []
                calculateViewState()
            }

            /// Checks if a given item is the last item currently loaded in the data source.
            /// - Parameter item: The item to check.
            /// - Returns: `true` if the item is the last one, `false` otherwise.
            public func isLast(_ item: DataType) -> Bool {
                items.last?.id == item.id
            }

            /// Starts reloading the data from the first page in a non-async context.
            ///
            /// The reload runs in a new task on the main actor, as `reload() async` does. Await the
            /// returned task's `value` to wait for the reload to finish, or cancel the task to cancel
            /// the reload: a reload cancelled before it starts changes nothing, and one cancelled
            /// while loading restores the page and state from before loading. Once
            /// started, the task keeps the data source alive until the request ends, even when nothing
            /// else uses the data source.
            ///
            /// Like `reload() async`, this does nothing for a data source created with
            /// ``init(items:)`` and never configured with page loaders.
            /// - Returns: The task performing the reload.
            @discardableResult
            public func reload() -> Task<Void, Never> {
                Task { @MainActor [weak self] in
                    await self?.reload()
                }
            }

            /// Loads the first page again, ignoring results from all earlier requests.
            ///
            /// A data source created with ``init(items:)`` and never configured with page loaders
            /// returns immediately: its items, state, count, page, ``refreshError``, and
            /// ``nextPageError`` are unchanged.
            ///
            /// While the state is `.displaying`, the reload is a refresh: the items stay visible, and a
            /// failure keeps them and sets ``refreshError``. In other states, the state is `.loading`
            /// and a failure sets it to `.error` with the error's description.
            /// If the reload is cancelled, the source restores the page and state it had before
            /// loading, so pagination continues and the reload can be retried.
            public func reload() async {
                guard let firstPageLoader, !Task.isCancelled else {
                    return
                }
                invalidateRequests()
                await loadFirstPage(with: firstPageLoader)
            }

            /// Loads the first page of data if no page is currently loaded.
            ///
            /// A data source created with ``init(items:)`` and never configured with page loaders
            /// returns immediately and changes nothing.
            ///
            /// Sets the state to `.loading` unless it is `.displaying`, performs the `firstPageLoader`
            /// operation, and updates the `items` and `state` based on the result. A failure sets the
            /// state to `.error` with the error's description, or keeps displayed items and sets
            /// ``refreshError``. Cancellation keeps the items and restores the state from before
            /// loading, so the load can be retried.
            ///
            /// The call is ignored while another request loads the first page. If that request is
            /// cancelled, a visible list loads the page again.
            public func load() async {
                guard let firstPageLoader, currentPage == nil, !Task.isCancelled else {
                    return
                }
                guard !isLoadingFirstPage else {
                    hasIgnoredLoad = true
                    return
                }
                await loadFirstPage(with: firstPageLoader)
            }

            private func loadFirstPage(
                with firstPageLoader: @MainActor @Sendable () async throws -> Results<DataType>
            ) async {
                if cancellationRestorePoint == nil {
                    cancellationRestorePoint = (currentPage, state)
                }
                let isRefreshing = if case .displaying = state {
                    true
                } else {
                    false
                }
                currentPage = nil
                let requestId = currentRequestId
                let nextPageLoader = configuredNextPageLoader
                isLoadingFirstPage = true
                hasIgnoredLoad = false
                if !isRefreshing {
                    state = .loading
                }
                defer {
                    if requestId == currentRequestId {
                        isLoadingFirstPage = false
                        cancellationRestorePoint = nil
                    }
                }

                do {
                    let response = try await firstPageLoader()
                    guard requestId == currentRequestId else {
                        return
                    }
                    guard !Task.isCancelled else {
                        restoreCancelledFirstPage()
                        return
                    }
                    currentPage = response
                    self.nextPageLoader = nextPageLoader
                    count = response.count
                    setItems(response.results)
                } catch {
                    guard requestId == currentRequestId else {
                        return
                    }
                    guard !Task.isCancelled, !(error is CancellationError) else {
                        restoreCancelledFirstPage()
                        return
                    }
                    os_log("%{private}@", log: .default, type: .error, String(describing: error))
                    if isRefreshing {
                        currentPage = cancellationRestorePoint?.page
                        refreshError = error
                        // Items can be removed or added while the refresh loads.
                        calculateViewState()
                    } else {
                        count = nil
                        missingIDs.formUnion(items.map(\.id))
                        items = []
                        state = .error(error.localizedDescription)
                    }
                }
            }

            private func restoreCancelledFirstPage() {
                guard let restorePoint = cancellationRestorePoint else {
                    return
                }
                currentPage = restorePoint.page
                if hasIgnoredLoad {
                    firstPageTrigger &+= 1
                }
                switch restorePoint.state {
                    case .displaying,
                         .empty:
                        // Items can be removed or added while the page loads.
                        calculateViewState()
                    default:
                        state = restorePoint.state
                }
            }

            private func invalidateRequests() {
                currentRequestId = UUID()
                isLoadingFirstPage = false
                isLoadingNextPage = false
                nextPageError = nil
                refreshError = nil
                nextPageTrigger &+= 1
            }

            /// Recalculates the state after a removal, without hiding that a first page is still loading.
            private func calculateViewStateAfterRemoval() {
                guard items.isEmpty, let restorePoint = cancellationRestorePoint else {
                    calculateViewState()
                    return
                }
                if case .displaying = restorePoint.state {
                    state = .displaying
                } else {
                    state = .loading
                }
            }

            /// Recalculates the current view state based on the loaded items and pages.
            ///
            /// If `items` is empty and no next page remains, the state is set to `.empty()`;
            /// otherwise, it's set to `.displaying`, so a list shows its loading row and
            /// requests the next page.
            func calculateViewState() {
                if items.isEmpty, !hasNext {
                    state = .empty()
                    return
                }

                state = .displaying
                os_log(
                    "ListDataSource<%{public}@>#%{public}@ changed to %{private}@ (count=%ld)",
                    log: .default,
                    type: .debug,
                    String(describing: DataType.self), debugId.uuidString, String(describing: state), items.count
                )
            }

            /// Loads the next page of data if available.
            ///
            /// This method checks if there's a next page and uses the loader configured with it to fetch it.
            /// Overlapping next-page calls are ignored; if the active request is cancelled, a visible
            /// loading row requests the page again. Cancellation and failure preserve the
            /// loaded items and the current page so the same page can be requested again;
            /// a failure is exposed through ``nextPageError``. Results from before a reload
            /// or clear are discarded.
            public func next() async {
                guard let page = currentPage, page.hasNext, !isLoadingFirstPage, !Task.isCancelled else {
                    return
                }
                guard !isLoadingNextPage else {
                    hasIgnoredNext = true
                    return
                }
                let requestId = currentRequestId
                isLoadingNextPage = true
                hasIgnoredNext = false
                nextPageError = nil
                defer {
                    if requestId == currentRequestId {
                        isLoadingNextPage = false
                        if Task.isCancelled, hasIgnoredNext {
                            nextPageTrigger &+= 1
                        }
                    }
                }

                do {
                    let newPage = try await nextPageLoader(page)
                    guard requestId == currentRequestId, !Task.isCancelled else {
                        return
                    }
                    nextPageTrigger &+= 1
                    currentPage = newPage
                    if newPage.reportsTotal, let total = newPage.count {
                        count = total
                    }
                    append(newPage.results)
                } catch {
                    guard requestId == currentRequestId, !Task.isCancelled else {
                        return
                    }
                    os_log("%{private}@", log: .default, type: .error, String(describing: error))
                    nextPageError = error
                }
            }

            /// A boolean indicating whether there are more pages of data to load.
            public var hasNext: Bool {
                currentPage?.hasNext == true
            }
        }

    }

#endif
