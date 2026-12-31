---
title: "Style buttons and toggles"
description: "Give buttons, links, toggles, and toolbar items the colors of your theme."
group: Guides
order: 3
---

# Style buttons and toggles

`applyThemedStyle` styles a `Button` or a `NavigationLink`. Choose a variant for how much the action must stand out.

```swift
import CalderTheme
import SwiftUI

struct OrderActions: View {
    var body: some View {
        VStack {
            Button("Buy") {}
                .applyThemedStyle()
            Button("Save for later") {}
                .applyThemedStyle(variant: .secondary())
            Button("Remove", role: .destructive) {}
                .applyThemedStyle(variant: .tertiary())
            Button("Forgot password?") {}
                .applyThemedStyle(.small, variant: .link())
        }
    }
}
```

![Buttons in light and dark mode: filled primary buttons, outlined secondary buttons, and plain tertiary and link buttons, each in blue, in red for destructive, and with a custom gradient](buttons.png)

| Variant | Look |
| --- | --- |
| `.primary()` | Filled. The default |
| `.secondary()` | Outlined |
| `.tertiary()` | Text only, with the padding of a button |
| `.link()` | Text only, without the padding |
| `.round()` | A circle for an icon |
| `.pill(bg:fg:)` | A capsule in the colors that you pass |

A button with the `.destructive` role is red, except a pill or a button with your own style. `destructive: true` does the same without the role.

The first argument sets the size of the text: `.small`, `.medium` (the default), `.large`, `.prominent`, or `.veryProminent`. `.large` uses the subheadline font, which is smaller than the body font of `.medium`.

## Use your own color or gradient

Every variant except the pill takes a `custom` style. It also replaces the color for a destructive action.

```swift
struct UpgradeButton: View {
    @Environment(\.theme) private var theme

    var body: some View {
        Button("Upgrade") {}
            .applyThemedStyle(variant: .primary(custom: theme.titleGradient))
    }
}
```

## Style a toggle

`applyThemedToggleStyle` turns a `Toggle` into a button that stays on. The variants have the same names as those of the buttons.

```swift
struct FavoriteToggle: View {
    @State private var isFavorite = false

    var body: some View {
        Toggle(isOn: $isFavorite) {
            Label("Favorite", systemImage: "star")
        }
        .applyThemedToggleStyle(variant: .secondary)
    }
}
```

![Six toggles that are on, in light and dark mode: primary, secondary, round, tertiary, pill, and link](toggles.png)

For a checkbox or a radio button, see [Let people pick options](/docs/calder-swiftui/documentation/pick-options/).

## Style a toolbar

`ToolbarButton`, `ToolbarMenu`, and `ToolbarTitle` go in a `toolbar`. An icon needs an `accessibilityLabel` for VoiceOver.

```swift
struct InboxScreen: View {
    var body: some View {
        NavigationStack {
            Text("No messages")
                .toolbar {
                    ToolbarTitle(title: "Inbox")
                    ToolbarButton(
                        placement: .primaryAction,
                        variant: .primary,
                        icon: Image(systemName: "square.and.pencil"),
                        accessibilityLabel: "New message"
                    ) {}
                }
        }
    }
}
```

![A toolbar in light and dark mode, with a blue round button that has a trash icon](toolbar-button.png)

The variants are `.regular`, `.title`, `.primary`, `.secondary`, and `.destructive`. To use one on a button of your own, apply `BarButtonStyle(variant:)`. `ToolbarButton` and `ToolbarMenu` hide the glass that the system draws behind the filled and outlined variants. For your own button, call `disableSharedBackground()` on its toolbar item. `ToolbarMenu` and `ToolbarTitle` are not available on watchOS.
