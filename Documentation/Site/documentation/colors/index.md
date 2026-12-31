---
title: "Create and adjust colors"
description: "Read hex colors, find a readable text color, and make lighter or darker shades."
group: Guides
order: 10
---

# Create and adjust colors

Use these helpers for colors that are not in your theme, such as the color of a tag that a server sends.

```swift
import CalderSwiftUI
import SwiftUI

struct TagLabel: View {
    let title: String
    let hex: String

    var body: some View {
        let fill = Color(rgb: hex) ?? .gray

        Text(title)
            .padding(vertical: 4, horizontal: 12)
            .background(LinearGradient(darken: fill), in: Capsule())
            .foregroundStyle(fill.contrastingTextColor())
    }
}
```

## Read a hex string

`Color(rgb:)` needs six digits, and `Color(rgba:)` needs eight. The string can start with `#` or `0x`. Both return `nil` for any other text, so give them a fallback.

`rgb` and `rgba` turn a color back into a string:

```swift
let text = Color(rgb: "#0A7F5A")?.rgb
```

## Keep text readable

`contrastingTextColor()` returns white or black: the one with the higher contrast ratio of WCAG 2. Pass `light` and `dark` for other candidates. `contrastRatio(with:)` returns the ratio, from 1 to 21.

In a dynamic color, light and dark mode can need different text. Pass the environment of your view:

```swift
struct Badge: View {
    @Environment(\.self) private var environment

    var body: some View {
        Text("New")
            .foregroundStyle(Color.accentColor.contrastingTextColor(in: environment))
            .background(Color.accentColor)
    }
}
```

## Make a shade

| Method | Effect |
| --- | --- |
| `lighten(amount:)` | Blends the color with white |
| `darken(amount:)` | Blends the color with black |
| `brighten(amount:)` | Raises the brightness, and keeps the hue |
| `dim(amount:)` | Lowers the brightness, and keeps the hue |

The amount is 0.15 unless you pass another. A shade of a dynamic color is dynamic too. `LinearGradient(darken:)` and `LinearGradient(lighten:)` go from a color to such a shade, with a default amount of 0.125.

## Use the colors of the system

`Color.systemBackground`, `Color.secondaryLabel`, `Color.separator`, and similar names of `UIColor` work on every platform.

## See also

- [Theming components](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/theming/): the colors of your app.
