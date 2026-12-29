# Calder for Swift

Calder contains application utilities for Swift and Apple platforms. The package separates each concern into a small Swift module and keeps Apple UI code out of the foundational targets.

## Products

- `CalderStdLib` contains the small set of Swift type helpers shared by the UI modules.
- `CalderUIKit` contains UIKit and AppKit helpers.
- `CalderSwiftUI` contains SwiftUI values, views, and extensions.
- `CalderTheme` provides reusable themed controls and layouts.

## Install

Add the package with a version requirement:

```swift
dependencies: [
    .package(
        url: "https://github.com/modern-swift-dev/calder-swiftui.git",
        from: "1.4.0"
    )
]
```

Then add only the products your target imports:

```swift
.product(name: "CalderSwiftUI", package: "calder-swiftui")
.product(name: "CalderTheme", package: "calder-swiftui")
```

### Packages that can't be combined with Calder

Calder depends on forks of two packages, `modern-swift-dev/swift-snapshot-testing` and `modern-swift-dev/swift-markdown-ui`. Swift Package Manager identifies a package by the last part of its URL, so it treats a fork and its original as the same package, and their version ranges don't overlap. An app or package that also depends on one of these can't resolve its packages, even when it uses only `CalderStdLib` or `CalderUIKit`, or needs the original only in a test target:

- `pointfreeco/swift-snapshot-testing`
- `gonzalezreal/swift-markdown-ui`

The error looks like this:

```text
error: Dependencies could not be resolved because root depends on 'calder-swiftui' 1.4.0..<2.0.0 and root depends on 'swift-snapshot-testing' 1.17.0..<2.0.0.
'calder-swiftui' >= 1.4.0 practically depends on 'swift-snapshot-testing' 3.1.0..<4.0.0 because no versions of 'calder-swiftui' match the requirement 1.4.1..<2.0.0 and 'calder-swiftui' 1.4.0 depends on 'swift-snapshot-testing' 3.1.0..<4.0.0.
```

To use snapshot testing or Markdown views beside Calder, depend on the forks instead. Their modules are still called `SnapshotTesting` and `MarkdownUI`, so your imports stay the same:

```swift
.package(url: "https://github.com/modern-swift-dev/swift-snapshot-testing", from: "3.1.0"),
.package(url: "https://github.com/modern-swift-dev/swift-markdown-ui", from: "3.5.0")
```

A package that you depend on can cause the same conflict if it depends on one of the originals. There is no workaround in that case.

## Documentation

The [Calder documentation site](https://modern-swift-dev.github.io/docs/calder-swiftui/) publishes guides and API documentation from `main`.

- [CalderStdLib API](https://modern-swift-dev.github.io/docs/calder-swiftui/api/calder-stdlib/documentation/calderstdlib/)
- [CalderSwiftUI API](https://modern-swift-dev.github.io/docs/calder-swiftui/api/calder-swiftui/documentation/calderswiftui/)
- [CalderTheme API](https://modern-swift-dev.github.io/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/)
- [CalderUIKit API](https://modern-swift-dev.github.io/docs/calder-swiftui/api/calder-uikit/documentation/calderuikit/)

The [central documentation repository](https://github.com/modern-swift-dev/docs) owns Astro, the shared theme, and website/API generation. It builds from `main` daily and on manual runs. Edit page Markdown in `Documentation/Site/` and keep DocC catalogs beside the module sources. See the [docs README](https://github.com/modern-swift-dev/docs/blob/main/README.md) for local build and preview commands. Do not commit generated HTML to this repository.

Release documentation is a separate archive. Build it locally with:

```sh
make documentation
```

The command creates `.build/documentation/Calder-Documentation.zip`, which documents the macOS and iOS API. Tagged GitHub releases attach that archive.

## Pagination

Create a `PaginatedList.DataSource` and call
`configureAndLoadIfNeeded(firstPageLoader:nextPageLoader:)` to install asynchronous
loaders and load the first page unless one is already loaded, for example in a view's
`task`. Call `configureAndLoad(firstPageLoader:nextPageLoader:)` to change the query,
`reload()` to refresh, and `next()` to request another page. A data source created
with `init(items:)` holds a fixed, in-memory list: `reload()` leaves it unchanged. The
loaded `items`, `count`, `state`, and `hasNext` are readable by client applications;
use the data source's mutation methods to insert, update, or remove items.

Refreshing keeps the loaded items on screen; a failed refresh keeps them and sets
`refreshError`. For pull to refresh, apply `.refreshable { await dataSource.reload() }`
to any `PaginatedList` view.

The data source and its loaders run on `@MainActor`. Reloading or clearing it
invalidates earlier requests, including outstanding next-page loads. Concurrent
requests for the same page are ignored. A request whose task is cancelled reports no
error, and a loading row that is still visible requests its page again.

`PaginatedList.Selection` writes every selection or deselection to its binding.
Multi-selection remains presented so callers can provide their own dismissal UI;
single-selection dismisses after choosing an item.

## Development

Install tools and hooks, then run the checks:

```sh
make setup
make format
make lint
make test
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for platform tests and release details.
