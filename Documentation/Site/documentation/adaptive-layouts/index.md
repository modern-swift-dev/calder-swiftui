---
title: "Adapt a layout to the available width"
description: "Change spacing, columns, and stacks with the size class, and wrap views to the next line."
group: Guides
order: 9
---

# Adapt a layout to the available width

An iPhone in portrait has a compact width. A full-screen iPad has a regular one. These helpers pick a value or a layout for each.

## Pick a value

`adaptiveValue(compact:regular:)` picks a number. `AdaptiveValue` does the same for any type. An unknown size class counts as compact.

```swift
import CalderSwiftUI
import SwiftUI

struct PhotoGrid: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let spacing = sizeClass.adaptiveValue(compact: 8, regular: 16)
        let count = AdaptiveValue(
            sizeClass: sizeClass,
            compact: 2,
            regular: 4
        ).value

        ScrollView {
            LazyVGrid(
                columns: Array(repeating: GridItem(spacing: spacing), count: count),
                spacing: spacing
            ) {
                ForEach(0 ..< 12, id: \.self) { _ in
                    Color.gray.frame(height: 100)
                }
            }
            .padding(spacing)
        }
    }
}
```

## Switch between a column and a row

`AdaptiveStack`, in `CalderTheme`, is a `VStack` in a compact width and an `HStack` otherwise. Its views keep their state and focus when the width changes.

```swift
import CalderTheme

struct ContactActions: View {
    var body: some View {
        AdaptiveStack { _ in
            Button("Call") {}
            Button("Send a message") {}
        }
    }
}
```

Without a size class, `AdaptiveStack` is a row, and `adaptiveValue` returns the compact value.

## Wrap views to the next line

`WrappingHStackLayout` places views in a row, and starts a new row when the next view does not fit. Use it for tags or a group of buttons.

```swift
struct TagCloud: View {
    let tags = ["Swift", "SwiftUI", "Accessibility", "Charts", "Forms"]

    var body: some View {
        WrappingHStackLayout(
            alignment: .leading,
            horizontalSpacing: 8,
            verticalSpacing: 8
        ) {
            ForEach(tags, id: \.self) { tag in
                StatusPill(text: tag, variant: .info)
            }
        }
    }
}
```

## See also

- [Build a form](/docs/calder-swiftui/documentation/build-a-form/): `FormFieldResponsive` puts a name above or beside its content.
