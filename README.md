# Calder for Swift

Calder has themed SwiftUI components for Apple platforms: buttons, forms, text fields, list rows, paginated lists, messages, charts, and barcode views. You define your colors once, and the components use them in light and dark mode. It also has small helpers for SwiftUI, UIKit, AppKit, and Swift types.

**[Read the documentation](https://modern-swift-dev.github.io/docs/calder-swiftui/)** for the guides, pictures of the components, and the API reference.

## Install

Add the package:

```swift title="Package.swift"
dependencies: [
    .package(
        url: "https://github.com/modern-swift-dev/calder-swiftui.git",
        from: "2.0.0"
    )
]
```

Then add only the products that your target imports:

```swift title="Package.swift"
.product(name: "CalderTheme", package: "calder-swiftui")
```

- `CalderTheme`: themed SwiftUI components.
- `CalderSwiftUI`: colors, gradients, size classes, and other helpers for SwiftUI views.
- `CalderUIKit`: Auto Layout, photo picking, images, and other helpers for UIKit and AppKit.
- `CalderStdLib`: small extensions of Swift and Foundation types.

Calder needs Swift 6.4, and iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, or newer.

> Calder can't be combined with `pointfreeco/swift-snapshot-testing` or `gonzalezreal/swift-markdown-ui`, because it depends on forks of them. See [Packages that can't be combined with Calder](https://modern-swift-dev.github.io/docs/calder-swiftui/documentation/package-conflicts/).

## Use

```swift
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

[Get started](https://modern-swift-dev.github.io/docs/calder-swiftui/documentation/getting-started/) builds a complete screen.

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md). Calder is available under the [MIT license](LICENSE).
