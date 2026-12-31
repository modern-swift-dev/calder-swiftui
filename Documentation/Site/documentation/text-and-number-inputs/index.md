---
title: "Take text, passwords, and numbers"
description: "Use themed fields that show an error message, limit their length, and parse numbers."
group: Guides
order: 2
---

# Take text, passwords, and numbers

The fields use the colors of the theme, and can show that a value is wrong.

- `InputText` takes one line of text. With `axis: .vertical`, it grows with the text, but it can't show an error.
- `InputPassword` takes a password, and has a button that shows it.
- `InputNumber` takes a whole number, as an `Int64?`.
- `InputDecimal` takes a number with a fraction, as a `Double?`.
- `TextView` takes several lines, with a character limit. Not on tvOS and watchOS.
- `AttributedTextView` takes formatted text, as an `AttributedString`. It has the same limits, and needs iOS 26, macOS 26, or newer. See [platform availability](/docs/calder-swiftui/documentation/platform-availability/).

## Show an error message

Set `invalid` when the value is wrong. The field gets a red border and shows `invalidMessage` below it. VoiceOver reads the message as the hint of the field.

```swift
import CalderTheme
import SwiftUI

struct SignInFields: View {
    @State private var username = ""
    @State private var password = ""
    @State private var submitted = false
    @FocusState private var isUsernameFocused: Bool

    var body: some View {
        VStack {
            InputText(
                text: $username,
                placeholder: "Username",
                leftAccessory: Image(systemName: "person"),
                invalid: submitted && username.isEmpty,
                invalidMessage: "Invalid username"
            )
            .focused($isUsernameFocused)

            InputPassword(
                text: $password,
                placeholder: "Password",
                leftAccessory: Image(systemName: "lock")
            )

            Button("Sign in") { submitted = true }
                .applyThemedStyle()
        }
        .onAppear { isUsernameFocused = true }
    }
}
```

![An invalid field in light and dark mode, with a red border, a red icon, and the text Invalid username below it](text-invalid.png)

Control the focus with the `focused(_:)` modifier of SwiftUI, as this sample does.

## Take a password

`InputPassword` hides the text until someone taps the eye button. In a sign-up form, pass `contentType: .newPassword` to the initializer, so that the system can suggest a password:

```swift
struct NewPasswordField: View {
    @State private var password = ""

    var body: some View {
        InputPassword(text: $password, placeholder: "New password", contentType: .newPassword)
    }
}
```

![A password field in light and dark mode, with a lock, dots, and an eye button](password.png)

## Take a number

A cleared field writes `nil`, so you can tell "empty" from zero.

```swift
struct OrderFields: View {
    @State private var quantity: Int64?
    @State private var weight: Double?

    var body: some View {
        VStack {
            InputNumber(
                value: $quantity,
                placeholder: "Quantity",
                maxIntegerDigits: 3
            )
            InputDecimal(
                value: $weight,
                placeholder: "Weight",
                maxFractionDigits: 2
            )
        }
    }
}
```

`InputDecimal` reads and shows the decimal separator of the environment's locale: "12,5" in French and "12.5" in English are the same value.

On [some platforms](/docs/calder-swiftui/documentation/platform-availability/), `InputNumber` also has initializers for a `Double` that is never `nil`. They write `0` for a cleared field. A number that their `isValid` closure rejects appears in the error color.

Calder has no field for currencies or percentages. Use `TextField(value:format:)` of SwiftUI for them.

## Take a longer text

`maxLength` limits the text and adds a counter below it. `height` sets a fixed height.

```swift
struct NoteField: View {
    @State private var note = ""

    var body: some View {
        TextView(
            text: $note,
            placeholder: "Add a note",
            maxLength: 100,
            height: 120
        )
    }
}
```

![A text area in light and dark mode, with the counter 100 / 100 characters below it](text-view.png)

A text that is too long is cut when the view appears. While someone types, only the new text is shortened.

## See also

- [Build a form](/docs/calder-swiftui/documentation/build-a-form/): put a field beside its name.
- [React to the keyboard](/docs/calder-swiftui/documentation/keyboard/)
