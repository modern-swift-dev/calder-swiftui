---
title: "Let people pick options"
description: "Use segments, radio buttons, or checkboxes for a short list of choices."
group: Guides
order: 4
---

# Let people pick options

Use one of these controls when all the choices fit on the screen. For a long list that loads from a server, use [`PaginatedList.Selection`](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/paginatedlists/#Let-people-select-items).

## Pick one with segments

Segments go to the next line when they don't fit. The ID of an item can have any type that is `Hashable` and `Sendable`, such as an enum.

```swift
import CalderTheme
import SwiftUI

enum Period: String, CaseIterable {
    case day = "Day"
    case week = "Week"
    case month = "Month"
}

struct PeriodPicker: View {
    @State private var period = Period.week

    var body: some View {
        SegmentedControl(
            items: Period.allCases.map { .init(id: $0, title: $0.rawValue) },
            selectedItem: $period
        )
    }
}
```

![Nine segments on three lines in light and dark mode, with the first one filled in blue](segments.png)

## Pick one with radio buttons

```swift
struct ShippingPicker: View {
    @State private var choice: Int64?

    var body: some View {
        RadioButtonGroup(
            choices: [
                .init(id: 1, text: "Standard"),
                .init(id: 2, text: "Express")
            ],
            selection: $choice
        )
    }
}
```

![Three radio buttons in light and dark mode, with the second one selected and outlined in blue](radio-buttons.png)

`nil` means that nothing is selected yet. People can't go back to it: a tap on the selected choice keeps it.

## Pick several with checkboxes

```swift
struct ToppingPicker: View {
    @State private var toppings: [Int64] = [1]

    var body: some View {
        CheckboxGroup(
            choices: [
                .init(id: 1, text: "Cheese"),
                .init(id: 2, text: "Olives"),
                .init(id: 3, text: "Peppers")
            ],
            selection: $toppings
        )
    }
}
```

![Three checkboxes in light and dark mode, with the first two checked and outlined in blue](checkboxes.png)

The IDs are in the order in which people selected them.

## Style one toggle

A single `Toggle` can have the same look:

```swift
struct TermsToggle: View {
    @State private var accepted = false

    var body: some View {
        Toggle("I accept the terms", isOn: $accepted)
            .applyCheckboxToggleStyle(fullWidth: true)
    }
}
```

`applyRadioButtonToggleStyle` does this for a radio button.
