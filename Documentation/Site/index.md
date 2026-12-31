---
title: "Calder"
description: "Themed SwiftUI components, and small helpers for SwiftUI, UIKit, AppKit, and Swift types."
---

SwiftUI gives you controls, but not the look of your app. Sooner or later each screen repeats the same work: brand colors for light and dark mode, button styles, form rows with an error message, a list that loads more rows, and views for the loading, empty, and error states.

Calder has these parts ready. You define your colors once in a theme, and the components below it in the view hierarchy use them, in light mode, in dark mode, and with Increase Contrast.

```swift title="SaveView.swift"
import CalderTheme
import SwiftUI

extension ThemeDefinition {
    static var brand: ThemeDefinition {
        var definition = ThemeDefinition()
        definition.primary = ThemeColor(lighten: "#0A7F5A", ratio: 0.1)
        return definition
    }
}

struct SaveView: View {
    @State private var name = ""

    var body: some View {
        VStack {
            InputText("Name", text: $name)
            Button("Save") {}
                .applyThemedStyle()
        }
        .environment(\.themeDefinition, .brand)
    }
}
```

Here is another screen, in Calder's default blue theme. It has themed toolbar buttons, a header, and list rows:

![A screen in light and dark mode, with Close and Save buttons, a greeting, and three rows with a title, a subtitle, a caption, and a chevron, on a light blue gradient](screen.png)

<a id="take-only-the-modules-your-app-uses"></a>
<a id="apple-platforms"></a>

## Four products

Calder is one package with four libraries. Import only what a target needs.

- `CalderTheme` has the themed SwiftUI components: buttons, forms, text fields, list rows, paginated lists, messages, charts, and barcode views.
- `CalderSwiftUI` helps you write your own SwiftUI views: colors from hex strings, contrast, gradients, padding, size classes, and the keyboard.
- `CalderUIKit` is for UIKit and AppKit code: Auto Layout, photo picking, images, colors, barcode images, maps, notifications, and web views.
- `CalderStdLib` has small extensions of Swift and Foundation types: strings, dates, ranges, arrays, and numbers.

`CalderTheme` uses the three others. `CalderSwiftUI` uses `CalderUIKit` and `CalderStdLib`. `CalderUIKit` uses `CalderStdLib`. A few components don't exist on every system: see [platform availability](/docs/calder-swiftui/documentation/platform-availability/).

## When not to use it

- **You want the look of the system.** Plain SwiftUI controls change with each release of the system. Calder's components keep their own look.
- **You need one small helper.** Your app then resolves all the packages that Calder depends on, even for `CalderStdLib`. Copy the few lines instead.
- **Your app uses the original Swift Snapshot Testing or MarkdownUI package.** Calder depends on forks of them, and Swift Package Manager can't combine a fork with its original. See [packages that can't be combined with Calder](/docs/calder-swiftui/documentation/package-conflicts/).

## Compared with plain SwiftUI

Calder's components are SwiftUI views and styles. You can use them beside the ones of the system, in the same screen.

| | Plain SwiftUI | Calder |
| --- | --- | --- |
| Brand colors | `tint(_:)`, an asset catalog, and environment values that you write | One [theme](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/theming/) in the environment, with colors for light, dark, and more contrast |
| Buttons | The styles of the system, or a `ButtonStyle` that you write | [Six variants](/docs/calder-swiftui/documentation/buttons/) that use the theme |
| `Form` | Rows in the style of each system | [Rows with one layout](/docs/calder-swiftui/documentation/build-a-form/), a mark for required fields, and [error messages](/docs/calder-swiftui/documentation/text-and-number-inputs/) |
| `List` | You write the code that loads the next page | [Paginated lists](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/paginatedlists/) that load, retry, group, and select |
| Loading, empty, and error states | `ProgressView`, `ContentUnavailableView`, and your own `switch` | [One view for all states](/docs/calder-swiftui/documentation/status-and-messages/) |
| Charts | Swift Charts: you build each chart from marks | [Five complete charts](/docs/calder-swiftui/documentation/charts/), drawn with Swift Charts |

<a id="getting-started"></a>
<a id="examples"></a>
<a id="api-documentation"></a>
<a id="source-and-docs"></a>

## Next steps

- [Get started](/docs/calder-swiftui/documentation/getting-started/): add the package and build a themed form.
- [Theming components](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/theming/): all the ways to define colors, and how to use them in your own views.
- [Paginated lists](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/paginatedlists/): load results page by page.
- [Scanning and generating barcodes](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/barcodes/): use the camera to read codes.
