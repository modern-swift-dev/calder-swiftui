# Paginated lists

Load pages of results on demand and display them in a list, grouped into sections, or as a
selection.

## Overview

``PaginatedList`` is a namespace for a main-actor, observable data source and the views that
display it:

- ``PaginatedList/DataSource`` loads pages, stores the loaded items, and exposes the loading
  ``PaginatedList/DataSource/state``.
- ``PaginatedList/Results`` is one page of a paginated response. When its items are `Codable`, it
  decodes JSON with `count`, `next`, and `results` keys, and an optional `hasNext` key.
- ``PaginatedList/Continuous`` shows the items in one list, ``PaginatedList/Grouped`` shows them
  in sections, and ``PaginatedList/Selection`` lets people pick one or several items.

Items must be `Identifiable` and `Sendable`; they don't need to be `Codable`.

The lists request the next page when people scroll to the end, so you only describe how to load
the first page and how to load the page after a given one.

### Display a paginated list

Create the data source once, for example in `@State`, and configure its loaders when the view
appears. SwiftUI runs `task` again when someone navigates back to the view, and
`configureAndLoadIfNeeded(firstPageLoader:nextPageLoader:)` then keeps the pages that are already
loaded, and the scroll position with them. The next-page loader receives the most recent page, so it can follow that page's `next`
URL or cursor.

```swift
import CalderTheme
import SwiftUI

struct Article: Identifiable, Codable, Sendable {
    let id: Int
    var title: String
}

func fetchArticles(from url: URL) async throws -> PaginatedList.Results<Article> {
    let (data, _) = try await URLSession.shared.data(from: url)
    return try JSONDecoder().decode(PaginatedList.Results<Article>.self, from: data)
}

struct ArticleList: View {
    @State private var dataSource = PaginatedList.DataSource<Article>(items: [])

    var body: some View {
        GenericStateView(state: dataSource.state) {
            PaginatedList.Continuous(dataSource: dataSource) { article in
                Text(article.wrappedValue.title)
            }
        }
        .task {
            await dataSource.configureAndLoadIfNeeded(
                firstPageLoader: {
                    try await fetchArticles(from: URL(string: "https://example.com/articles")!)
                },
                nextPageLoader: { page in
                    guard let next = page.next else {
                        return PaginatedList.Results(results: [])
                    }
                    return try await fetchArticles(from: next)
                }
            )
        }
    }
}
```

``GenericStateView`` shows a progress indicator while the first page loads, an empty or error
indicator when there are no items or the first page fails, and the list once items are available.
The error indicator shows the error's `localizedDescription`. Call the data source's `reload()` to
retry a failed first page, for example from a refresh action.

The binding each row receives follows the item's ID, not its position. A row can write to it after
waiting, for example once a server has saved a change: the write reaches the same item even when
the list changed in the meantime, and does nothing when the item is gone.

To show another collection in the same list, for example from a category picker, pass a different
data source to it. The list requests the new source's first page when it has none, and then loads
only that source's pages.

### Refresh loaded items

Reloading while items are loaded is a refresh. The items stay visible and `state` stays
`.displaying` until the new first page replaces them. When a refresh fails, the data source keeps
the items, count, and page, so pagination continues, and exposes the failure as `refreshError`.
The next reload clears it.

Call `configureAndLoad(firstPageLoader:nextPageLoader:)` to show another query, for example after a
filter change: it always loads the first page. The new next-page loader takes over once the new first page is loaded. If
that load fails or is cancelled, the old items stay and keep loading the old query's pages, and
`reload()` tries the new query again.

### Add pull to refresh

The paginated list views don't install a refresh action themselves. SwiftUI passes
`refreshable(action:)` down through the environment to the list inside every
``PaginatedList`` view, and `reload()` is `async`, so apply the modifier and await the reload:

```swift
struct RefreshableArticleList: View {
    let dataSource: PaginatedList.DataSource<Article>

    var body: some View {
        PaginatedList.Continuous(dataSource: dataSource) { article in
            Text(article.wrappedValue.title)
        }
        .refreshable {
            await dataSource.reload()
        }
    }
}
```

The refresh indicator stays visible until the reload finishes. The loaded items stay visible while
it runs, and a failed refresh keeps them and sets `refreshError`, so show that error yourself, for
example in an alert.

To show items in sections, pass a grouping key to ``PaginatedList/Grouped``. By default, sections
are sorted by key with `localizedStandardCompare(_:)`. Pass a `sectionOrder` comparator over the
key to sort them another way, for example
`sectionOrder: String.StandardComparator(.localizedStandard, order: .reverse)` for descending order:

```swift
struct ArticleSections: View {
    let dataSource: PaginatedList.DataSource<Article>

    var body: some View {
        PaginatedList.Grouped(
            dataSource: dataSource,
            groupBy: { article in String(article.wrappedValue.title.prefix(1)) }
        ) { article in
            Text(article.wrappedValue.title)
        }
    }
}
```

### Let people select items

``PaginatedList/Selection`` writes each change to a binding. Selecting an item in
``PaginatedList/Selection/Mode/single`` mode dismisses the view, while
``PaginatedList/Selection/Mode/multi(max:)`` keeps it presented.

```swift
struct ArticlePicker: View {
    let dataSource: PaginatedList.DataSource<Article>
    @Binding var isPresented: Bool
    @Binding var selectedArticles: [Article]

    var body: some View {
        PaginatedList.Selection(
            isPresented: $isPresented,
            selection: $selectedArticles,
            mode: .multi(max: 3),
            model: dataSource
        ) { article in
            Text(article.title)
        }
    }
}
```

`PaginatedList.Selection.Mode.multi(max:)` expresses no limit only with `nil`. A maximum of `0`
permits no new selections, while selected items can still be deselected. Once the limit is
reached, unselected items are disabled.

Selected `PaginatedList.Selection` rows carry the `isSelected` accessibility trait.

`PaginatedList.Selection` keeps the binding in sync with the data source:

- An item removed explicitly, for example with `remove(_:)` or `removeAll()`, is always deselected.
- After a refresh, a selected item that isn't in the first page can still be on a later one, so it
  stays selected and counts towards the limit while the refreshed list has more pages. It is
  deselected once the last page is loaded and the item is missing.
- Selected items that haven't been loaded yet, such as items on a later page, stay selected.
- Passing another data source to the view keeps the selection.

The other selected items are replaced with their loaded values.

### Retry a failed next page

A failed next page in `PaginatedList.DataSource` keeps the loaded items and the current page.
Reaching the end of the list again never reloads the first page. The failure is exposed as
`nextPageError`, and the continuous and grouped lists show a row that retries the failed page.
The row's text comes from the CalderTheme string catalog.
The grouped list requests the next page when its end is reached, whichever sections the page fills.
Every list requests the following page after a page that adds no new items, including an empty
first page.

When the loading row scrolls off screen, its request is cancelled and its result is discarded. If
the row is visible again by the time that request ends, the list requests the page again. A loader
that throws `CancellationError` while its own task isn't cancelled, for example because it awaits a
shared task that was cancelled, has failed: the error is exposed as `nextPageError`, with a row to
retry. A page that fills the screen doesn't request the following page until people scroll to it.

### Cancel and replace content

The data source and its loaders run on the main actor. A reload makes the data source ignore the
results of earlier requests, including a next page that is still loading. While a page loads, other
calls of `load()` or `next()` for the same page are ignored.

Cancelling a first-page load or reload keeps the loaded items and restores the page and state
from before loading, so pagination continues and the load can be retried.

`PaginatedList.DataSource.replaceAll` discards results from requests started before it. Replacing
with a `Results` page makes it the current page; replacing with values ends pagination.

`PaginatedList.DataSource.append(item:after:)` moves and updates an item that is already
loaded instead of inserting a duplicate ID.

A data source created with `PaginatedList.DataSource.init(items:)` holds in-memory items and has
no page loaders, so `reload()` and `load()` change nothing until you call
`configureAndLoadIfNeeded(firstPageLoader:nextPageLoader:)` or
`configureAndLoad(firstPageLoader:nextPageLoader:)`. Use `replaceAll(values:)` to change its items.

### Count items and decode pages

`PaginatedList.DataSource.count` is the total reported by the server. Every loaded page that
includes a count updates it, while local edits leave it unchanged. A last page created with
`Results(results:)` has no total, so it keeps the one reported earlier. Use `items.count` for the number
of loaded items. A data source created with no items starts in the empty state. A data source
with no items but a next page stays in the displaying state, so the list requests that page. While
no items are loaded, an edit that changes nothing, such as removing an item that isn't loaded, keeps
the loading or error state.

`PaginatedList.Results` encodes `hasNext`. Decoding uses an explicit `hasNext` value when present
and otherwise derives it from `next` and `results`, so cursor-based APIs can return `hasNext`
without a `next` URL.
