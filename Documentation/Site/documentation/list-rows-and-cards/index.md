---
title: "Build list rows, cards, and tiles"
description: "Compose rows with a title and details, group content in cards, and show counts in tiles."
group: Guides
order: 5
---

# Build list rows, cards, and tiles

These views hold the content of a screen. They take their colors from the theme.

## Show a row

`ListRow` with a `title` draws a complete card with a border, and a chevron unless you turn it off:

```swift
import CalderTheme
import SwiftUI

struct OrderList: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack {
            ListRow(
                icon: .shippingbox,
                title: "Order 1042",
                subtitle: "2 items",
                detail: "Today"
            )
            ListRow(
                title: "Archived orders",
                background: theme.background2,
                showChevron: false
            )
        }
    }
}
```

![Two rows in light and dark mode: one with an icon, a title, a subtitle, a caption, a detail, and a chevron, and one with a gray background](list-row.png)

The icon is an `SFSymbol` from the [SFSafeSymbols](https://github.com/SFSafeSymbols/SFSafeSymbols) package.

## Compose your own row

Pass views to `ListRow` for everything else. This row has a flat background and fits in a `List`. In a compact width, `compactDetailPositioning` moves the detail above the content.

```swift
struct MemberRow: View {
    var body: some View {
        ListRow(
            content: {
                ListRowBody(title: "Jane Appleseed", subtitle: "Designer")
            },
            header: { FramedIcon(icon: Image(systemName: "person")) },
            detail: { StatusPill(text: "Active", variant: .success) },
            accessory: Image(systemName: "chevron.forward"),
            compactDetailPositioning: .topTrailing
        )
    }
}
```

## Load rows page by page

When a server returns results in pages, use a `PaginatedList` view instead of `List`. It loads the next page when people reach the end.

![A paginated list in light and dark mode, with five rows that have a title, two lines of text, and a chevron](pages.png)

[Paginated lists](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/paginatedlists/) explains the data source, sections, selection, pull to refresh, and errors.

## Put content in a card

`cardify()` adds padding, a material background, a border, and a shadow to any view.

```swift
struct WelcomeCard: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("Card title").font(.headline)
            Text("This is a sample card.")
        }
        .cardify()
    }
}
```

![A card in light and dark mode, with a title and one line of text](card.png)

The background is always a material, so the background colors of the theme don't change it. `thick: true` uses the thick material.

## Show counts in tiles

A `Tile` is a button with an icon, a label, and a value. `Tiles` puts one main tile above the others in a compact width, and beside them in a regular width. `Header` holds the content at the top of a list.

```swift
struct TaskOverview: View {
    var body: some View {
        List {
            Header(mode: .plain) {
                Tiles { _ in
                    Tile(
                        icon: Image(systemName: "checkmark.circle"),
                        label: "To do",
                        text: "12",
                        variant: .info
                    ) {}
                } secondaryTiles: { _ in
                    [
                        Tile(
                            icon: Image(systemName: "xmark.octagon"),
                            label: "Overdue",
                            text: "3",
                            variant: .error
                        ) {},
                        Tile(
                            icon: Image(systemName: "tray"),
                            label: "Inbox",
                            text: "0",
                            variant: .loading
                        ) {}
                    ]
                }
            }
        }
        .listStyle(.plain)
    }
}
```

![Five tiles in light and dark mode: an empty one, a loading one with gray placeholders, and info, warning, and error tiles in blue, yellow, and red](tiles.png)

A `.loading` tile hides its label and value behind placeholders.

## Fold a section

```swift
struct DetailsSection: View {
    var body: some View {
        DisclosureGroup("Details") {
            Text("This is the content of the group.")
        }
        .disclosureGroupStyle(ThemedDisclosureGroupStyle())
    }
}
```

This style is not available on tvOS and watchOS.
