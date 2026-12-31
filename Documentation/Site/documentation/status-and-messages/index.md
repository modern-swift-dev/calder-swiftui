---
title: "Show status, messages, and loading states"
description: "Tell people what happened, and what a screen shows while it has no content."
group: Guides
order: 6
---

# Show status, messages, and loading states

Use a pill for a short status, a message box for a sentence, and a state view for a whole screen.

## Show a status

```swift
import CalderTheme
import SwiftUI

struct DeliveryStatus: View {
    var body: some View {
        HStack {
            Text("Deliveries")
            Spacer()
            StatusPill(text: "On time", variant: .success)
        }
        .cardify()
    }
}
```

![Five status pills in light and dark mode: one with custom colors in red, then info in blue, success in green, warning in yellow, and error in red](pills.png)

The variants are `.info`, `.success`, `.warn`, and `.error`. For another color, use `StatusPill(text:background:foreground:)`.

## Show a message

```swift
struct UploadFailure: View {
    var body: some View {
        MessageBox(
            variant: .warn,
            title: "Upload failed",
            message: "The photo is kept on this device until you are online."
        )
    }
}
```

![A warning message in light and dark mode, with a yellow triangle, a title, and a text](message.png)

A message box has the same four variants. VoiceOver reads the severity, the title, and the message as one element. `.custom(icon:background:foreground:)` sets your own look, and VoiceOver then reads no severity.

## Show a loading, empty, or error state

`GenericStateView` shows your content only when the state is `.displaying`. For the other states, it shows a progress indicator, or an icon with a message.

```swift
struct SearchResults: View {
    @State private var state = GenericState.pristine("Search for a city")
    @State private var cities: [String] = []

    var body: some View {
        GenericStateView(state: state) {
            List(cities, id: \.self) { city in
                Text(city)
            }
        }
        .task {
            state = .loading
            do {
                cities = try await findCities()
                state = cities.isEmpty ? .empty("No city found") : .displaying
            } catch {
                state = .error(error.localizedDescription)
            }
        }
    }
}

func findCities() async throws -> [String] {
    ["Montréal", "Toronto"]
}
```

![The error state in light and dark mode, with a red triangle above the word Error](state.png)

`.pristine`, `.empty`, and `.error` take an optional message and an optional image. The data source of a [paginated list](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/paginatedlists/) has a `state` that you can pass to this view.

## See also

- [Draw charts](/docs/calder-swiftui/documentation/charts/#show-progress) for progress bars and circles.
