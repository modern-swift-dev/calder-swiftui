---
title: "Getting started"
description: "Add Calder to an app, define a theme, and build a form with it."
group: Start
---

<a id="content"></a>
<a id="add-the-package-then-build-a-screen"></a>

# Getting started

Add the package, define a theme, and build a form that uses it.

<a id="1-check-platform-requirements"></a>
<a id="2-add-the-package"></a>

## Add the package

In an Xcode project, choose **File > Add Package Dependencies…**, enter `https://github.com/modern-swift-dev/calder-swiftui.git`, and add `CalderTheme` to your app target.

In a Swift package, add the dependency to your manifest:

```swift title="Package.swift"
dependencies: [
    .package(
        url: "https://github.com/modern-swift-dev/calder-swiftui.git",
        from: "{{version}}"
    )
]
```

<a id="3-select-products"></a>

Then add the products that your target imports. This guide needs only `CalderTheme`:

```swift title="Package.swift"
.target(
    name: "MyApp",
    dependencies: [
        .product(name: "CalderTheme", package: "calder-swiftui")
    ]
)
```

The `platforms` of your package must be at least as new as those of Calder, which the [overview](/docs/calder-swiftui/) shows. The overview also says [what each of the four products is for](/docs/calder-swiftui/#four-products).

<a id="packages-that-cant-be-combined-with-calder"></a>

> If Swift Package Manager reports that dependencies could not be resolved because of `swift-snapshot-testing` or `swift-markdown-ui`, read [Packages that can't be combined with Calder](/docs/calder-swiftui/documentation/package-conflicts/).

<a id="4-define-your-theme"></a>

## Define your theme

A `ThemeDefinition` holds the colors of the components. Start from the defaults and change what you need. Here the accent color is green, and dark mode uses a slightly lighter shade of it.

```swift title="BrandTheme.swift"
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

<a id="5-build-the-screen"></a>

## Build the form

The form has a text field, a switch, and a button. To color your own views, read the theme from the environment, as this screen does for its background.

```swift title="ProfileScreen.swift"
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
                    MessageBox(
                        variant: .success,
                        title: "Saved",
                        message: "Your profile is up to date."
                    )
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

- `FormField`, `FormSwitch`, and `FormHeader` give the rows the same layout.
- `applyThemedStyle()` styles a button with the accent color.
- `applyThemedCell()` gives your own rows the insets and the clear background of the form rows.

`scrollContentBackground(_:)` is not available on tvOS. Remove that line there.

<a id="6-apply-the-theme"></a>

## Apply the theme

Put the definition in the environment near the root of your app. The Calder components below it use your colors, in light and dark mode. [Charts and progress views](/docs/calder-swiftui/documentation/charts/#colors) are an exception.

```swift title="MyApp.swift"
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

Run the app. The **Save** button turns on when you type a name. Tap it to see the success message.

<a id="camera-access-for-barcode-scanning"></a>

> The barcode scanner needs `NSCameraUsageDescription` in your `Info.plist`, or the system terminates the app. See [Declare camera usage](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/barcodes/#Declare-camera-usage).

## Next steps

- [Theming components](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/theming/)
- [Build a form](/docs/calder-swiftui/documentation/build-a-form/)
- [Style buttons and toggles](/docs/calder-swiftui/documentation/buttons/)
- [Paginated lists](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/paginatedlists/)
