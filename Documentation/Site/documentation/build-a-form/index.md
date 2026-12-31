---
title: "Build a form"
description: "Lay out labels, fields, switches, dates, and actions in rows that look the same."
group: Guides
order: 1
---

# Build a form

Calder's form rows give a label and a control the same height, padding, and background on every screen. Put them in a `List`.

```swift
import CalderTheme
import SwiftUI

struct TripForm: View {
    @State private var destination = ""
    @State private var departure = Date.now
    @State private var wantsAlerts = true

    var body: some View {
        List {
            Section {
                FormField(name: "Destination", mandatory: true) {
                    InputText("City", text: $destination)
                }
                FormDatePicker(
                    name: "Departure",
                    mode: .date,
                    min: .now,
                    value: $departure
                )
                FormSwitch(name: "Alerts", value: $wantsAlerts)
            } header: {
                FormHeader(title: "Trip", mandatory: true)
            }

            FormButton(text: "Clear", destructive: true) {
                destination = ""
            }
        }
    }
}
```

| View | Row |
| --- | --- |
| `FormHeader` | The title of a section |
| `FormField` | A name, and any content at the end of the line |
| `FormFieldResponsive` | A name above the content in a compact width, and beside it in a regular width |
| `FormSwitch` | A name and a switch in the primary color |
| `FormDatePicker` | A name and a date picker, in a responsive row. Not available on tvOS |
| `FormButton` | A centered button for an action on the form |

`mandatory: true` adds a red asterisk to the name. It does not check the value: you decide when the form is complete.

![A form in light and dark mode: a section title with a red asterisk, then a row with a name, a value, and a chevron](header.png)

## Choose a date or a time

`mode` is `.date`, `.time`, or `.dateAndTime`, which is the default. `min` and `max` limit the choice. The picker follows the locale, calendar, and time zone of the environment, unless you pass others.

![A row in light and dark mode, with the name Date & Time above a date and a time](date-picker.png)

## Open another screen from a row

Without content, `FormFieldResponsive` shows a chevron. Use it as the label of a link, and hide the one that the system adds:

```swift
struct SettingsList: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink {
                    TripForm()
                } label: {
                    FormFieldResponsive(name: "Next trip")
                }
                .navigationLinkIndicatorVisibility(.hidden)
            }
        }
    }
}
```

`accessory` replaces the chevron with another image. Pass a symbol with a direction, such as `chevron.forward`, for an image that must point the other way in a right-to-left language.

## Add your own rows

`applyThemedCell()` gives a view the insets and the clear background of the form rows, and hides the separator where the system can.

```swift
struct TripNotes: View {
    var body: some View {
        List {
            FormField(name: "Seat") {
                Text("12A")
            }
            Text("The gate opens 30 minutes before departure.")
                .applyThemedCell()
        }
    }
}
```

## Translate the labels

A `String`, also when it is a literal, appears as it is. To look a name up in a string catalog, pass a `LocalizedStringResource`. This rule is the same for all components: see [Localized text](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/#Localized-text).

```swift
let row = FormSwitch(
    name: LocalizedStringResource("trip.alerts"),
    value: .constant(true)
)
```

## See also

- [Take text, passwords, and numbers](/docs/calder-swiftui/documentation/text-and-number-inputs/)
- [Let people pick options](/docs/calder-swiftui/documentation/pick-options/)
