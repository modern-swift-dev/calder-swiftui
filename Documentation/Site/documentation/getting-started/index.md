---
title: "Getting started with Calder"
description: "Add Calder to your package and build a themed SwiftUI screen."
---

Getting started

# Add the package, then build a screen.

Calder is split into four products. Add only the ones your target imports. At the end of this page you have a themed form screen built with CalderTheme.

## 1. Check platform requirements

Calder needs Swift 6.4 or later and supports iOS 18, macOS 15, tvOS 18, watchOS 11, and visionOS 2.

## 2. Add the package

Add Calder to your package manifest with a version requirement. In an Xcode project, choose **File > Add Package Dependencies** and enter the same URL.

Package.swift

```swift
dependencies: [
    .package(
        url: "https://github.com/modern-swift-dev/calder-swiftui.git",
        from: "{{version}}"
    )
]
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

## 3. Select products

The screen below imports CalderTheme. Your package must declare platforms at least as new as Calder's, for example `platforms: [.iOS(.v18), .macOS(.v15)]`.

Package.swift target

```swift
.target(
    name: "MyApp",
    dependencies: [
        .product(name: "CalderTheme", package: "calder-swiftui")
    ]
)
```

The products are:

- `CalderStdLib`: small helpers for strings, dates, ranges, and numbers.
- `CalderUIKit`: UIKit and AppKit helpers, such as Auto Layout constraints.
- `CalderSwiftUI`: SwiftUI colors, gradients, and view extensions.
- `CalderTheme`: themed controls, forms, lists, and charts.

## 4. Define your theme

A `ThemeDefinition` holds the colors that Calder's components use. Start from the defaults and change what you need. Here the accent color is green, and dark mode uses a slightly lighter shade of it.

BrandTheme.swift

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
```

## 5. Build the screen

This form has a text field, a switch, and a save button. `FormField`, `FormSwitch`, and `FormHeader` give the rows a consistent layout. `InputText` is the text field. `applyThemedStyle()` styles a button with the accent color, and `applyThemedCell()` removes the usual list row background from your own rows.

To color your own views, read the theme from the environment, as the screen does for its background.

ProfileScreen.swift

```swift
import CalderTheme
import SwiftUI

struct ProfileScreen: View {
    @Environment(\.theme) private var theme
    @State private var name = ""
    @State private var newsletter = false
    @State private var saved = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    FormField(name: "Name", mandatory: true) {
                        InputText("Jane Appleseed", text: $name)
                    }
                    FormSwitch(name: "Newsletter", value: $newsletter)
                } header: {
                    FormHeader(title: "Profile")
                }

                if saved {
                    MessageBox(variant: .success, title: "Saved", message: "Your profile is up to date.")
                        .applyThemedCell()
                }

                Button {
                    saved = true
                } label: {
                    Text("Save")
                        .frame(maxWidth: .infinity)
                }
                .applyThemedStyle()
                .disabled(name.isEmpty)
                .applyThemedCell()
            }
            .scrollContentBackground(.hidden)
            .background(theme.backgroundGradient)
            .navigationTitle("Profile")
        }
    }
}
```

`scrollContentBackground(_:)` is not available on tvOS. Remove that line there.

## 6. Apply the theme

Put the definition in the environment near the root of your app. Every Calder component below it uses your colors, in both light and dark mode.

MyApp.swift

```swift
import CalderTheme
import SwiftUI

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ProfileScreen()
                .environment(\.themeDefinition, .brand)
        }
    }
}
```

Run the app. The **Save** button turns on when you type a name, and tapping it shows the success message.

## Camera access for barcode scanning

`BarcodeScanner` and `BarcodeSelector` in CalderTheme use the camera. An app that shows either view must add `NSCameraUsageDescription` to its `Info.plist` with a message that explains why it needs the camera. Without that key, the system terminates the app the first time the view accesses the camera.

Info.plist

```xml
<key>NSCameraUsageDescription</key>
<string>The camera scans barcodes and QR codes.</string>
```

## Next steps

- [Examples](/docs/calder-swiftui/examples/) for each of the four products.
- The [documentation index](/docs/calder-swiftui/documentation/) links every product's API reference.
- For package internals and contribution instructions, [open the repository ↗](https://github.com/modern-swift-dev/calder-swiftui).
