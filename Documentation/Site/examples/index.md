---
title: "Calder examples"
description: "Short examples for CalderStdLib, CalderSwiftUI, CalderTheme, and CalderUIKit."
---

Examples

# Common tasks, one library at a time.

Add the products you need first, as shown in [Getting started](/docs/calder-swiftui/documentation/getting-started/).

## CalderStdLib

### Trim strings, shift dates, and clamp values

These helpers extend standard library and Foundation types.

```swift
import CalderStdLib
import Foundation

struct Member {
    let id: Int
    let name: String
}

func summarize(_ members: [Member]) {
    // At most 12 characters. A shorter name is returned whole.
    let shortNames = members.map { $0.name.substr(len: 12) }

    // Look members up by ID. The last duplicate wins.
    let byID = members.hashMap { ($0.id, $0) }

    // Calendar-aware date arithmetic.
    let nextWeek = Date.now.plusDay(7)

    // Keep a value inside a range.
    let progress = (0.0 ... 1.0).clampedValue(1.4) // 1.0

    print(shortNames, byID.count, nextWeek, progress)
}
```

See the [CalderStdLib reference](/docs/calder-swiftui/api/calder-stdlib/documentation/calderstdlib/).

## CalderSwiftUI

### Build colors from hex strings

`Color(rgb:)` returns `nil` for an invalid string, so give it a fallback. `contrastingTextColor()` picks white or black, whichever is easier to read on the color.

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

### Adapt to the size class

`adaptiveValue(compact:regular:)` picks a number for the current size class. `AdaptiveValue` does the same for any type. An unknown size class counts as compact.

```swift
import CalderSwiftUI
import SwiftUI

struct PhotoGrid: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let spacing = sizeClass.adaptiveValue(compact: 8, regular: 16)
        let count = AdaptiveValue(sizeClass: sizeClass, compact: 2, regular: 4).value

        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(spacing: spacing), count: count), spacing: spacing) {
                ForEach(0 ..< 12, id: \.self) { _ in
                    Color.gray.frame(height: 100)
                }
            }
            .padding(spacing)
        }
    }
}
```

### React to the keyboard

The `keyboardObserver` environment value reports whether the keyboard is showing. It is available on iOS and visionOS.

```swift
import CalderSwiftUI
import SwiftUI

struct NoteEditor: View {
    @Environment(\.keyboardObserver) private var keyboard
    @State private var note = ""

    var body: some View {
        VStack {
            TextEditor(text: $note)

            if !keyboard.visible {
                Text("\(note.count) characters")
            }
        }
    }
}
```

See the [CalderSwiftUI reference](/docs/calder-swiftui/api/calder-swiftui/documentation/calderswiftui/).

## CalderTheme

Every component here reads its colors from the environment's theme definition. [Getting started](/docs/calder-swiftui/documentation/getting-started/#4-define-your-theme) shows how to set yours, and [Theming components](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/theming/) explains the color tokens.

### Load a paginated list

`PaginatedList.DataSource` loads pages as people scroll. `GenericStateView` shows the loading, empty, and error states of the first page. SwiftUI runs `task` again when someone navigates back to the list, and `configureAndLoadIfNeeded` then keeps the pages that are already loaded.

```swift
import CalderTheme
import SwiftUI

struct Article: Identifiable, Codable, Sendable {
    let id: Int
    var title: String
}

func fetchArticles(from url: URL) async throws -> PaginatedList.Results<Article> {
    let (data, _) = try await URLSession.shared.data(from: url)
    return try JSONDecoder().decode(PaginatedList.Results<Article>.self, from: data)
}

struct ArticleList: View {
    @State private var dataSource = PaginatedList.DataSource<Article>(items: [])

    var body: some View {
        GenericStateView(state: dataSource.state) {
            PaginatedList.Continuous(dataSource: dataSource) { article in
                Text(article.wrappedValue.title)
            }
            .refreshable {
                await dataSource.reload()
            }
        }
        .task {
            await dataSource.configureAndLoadIfNeeded(
                firstPageLoader: {
                    try await fetchArticles(from: URL(string: "https://example.com/articles")!)
                },
                nextPageLoader: { page in
                    guard let next = page.next else {
                        return PaginatedList.Results(results: [])
                    }
                    return try await fetchArticles(from: next)
                }
            )
        }
    }
}
```

The decoder expects a `results` key, with optional `count`, `next`, and `hasNext` keys. See [Paginated lists](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/paginatedlists/) for sections, selection, and retries.

### Show status and a chart

```swift
import CalderTheme
import SwiftUI

struct Dashboard: View {
    @State private var range = "week"

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                SegmentedControl(
                    items: [
                        .init(id: "week", title: "Week"),
                        .init(id: "month", title: "Month")
                    ],
                    selectedItem: $range
                )

                HStack {
                    Text("Deliveries")
                    Spacer()
                    StatusPill(text: "On time", variant: .success)
                }
                .cardify()

                PercentBar(value: 18, total: 24, text: "orders shipped")

                VerticalBarChart(
                    title: "Orders",
                    xAxisLabel: "Day",
                    leftYAxisTitle: "Orders",
                    points: [
                        .init(name: "Mon", value: 12),
                        .init(name: "Tue", value: 18),
                        .init(name: "Wed", value: 9)
                    ]
                )
                .frame(height: 240)
            }
            .padding()
        }
    }
}
```

`LineChart`, `HorizontalBarChart`, `ParetoChart`, and `LaneChart` cover other shapes of data.

### Scan a barcode

`BarcodeScanner` is available on iOS. Add `NSCameraUsageDescription` to your `Info.plist` first, or the system terminates the app.

```swift
import AVFoundation
import CalderTheme
import SwiftUI

struct TicketScanner: View {
    @State private var result: BarcodeScanner.ScanResult?

    var body: some View {
        VStack {
            BarcodeScanner(result: $result, state: .scanning, supportedTypes: [.qr, .ean13])

            if let result {
                Text(result.payload)
                Button("Scan another code") {
                    self.result = nil
                }
            }
        }
    }
}
```

[Scanning and generating barcodes](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/barcodes/) covers continuous scanning, the torch, zoom, and permissions.

See the [CalderTheme reference](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/).

## CalderUIKit

### Lay out views with constraints

`NSLayoutConstraint.activate` takes a builder. Each helper returns constraints, and the builder activates them together. You still set `translatesAutoresizingMaskIntoConstraints` yourself.

```swift
import CalderUIKit
import UIKit

final class WelcomeViewController: UIViewController {
    private let titleLabel = UILabel()
    private let startButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.text = "Welcome"
        startButton.setTitle("Start", for: .normal)

        for subview in [titleLabel, startButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }

        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate {
            titleLabel.topAnchor.eq(safeArea.topAnchor, constant: .spacingLarge)
            titleLabel.pinnedHorizontally(to: safeArea, margin: .spacingMedium)
            startButton.centered(on: view)
        }
    }
}
```

The builder also works with AppKit views on macOS.

### Pick photos

`pickImages(source:limit:)` presents the system picker and returns the images. It returns an empty array when the user cancels. This example is for iOS.

```swift
import CalderUIKit
import UIKit

final class AttachmentViewController: UIViewController {
    private(set) var thumbnails: [UIImage] = []

    func addPhotos() {
        Task {
            do {
                let images = try await pickImages(source: .photoLibrary, limit: 3)
                // The longer side of each copy is 200 points.
                thumbnails = images.map { $0.resizeToFit(200) }
            } catch {
                print("Could not pick photos: \(error.localizedDescription)")
            }
        }
    }
}
```

The camera source needs `NSCameraUsageDescription` in your `Info.plist`.

### Generate a barcode

`BarcodeGenerator` makes QR, Code 128, and PDF417 images. It returns `nil` when it cannot encode the text. It is available on every platform except watchOS.

```swift
import CalderUIKit
import SwiftUI

struct TicketCode: View {
    let ticketID: String

    var body: some View {
        if let code = BarcodeGenerator.qr.createImage(barcode: ticketID) {
            code
                .resizable()
                .scaledToFit()
                .frame(width: 200, height: 200)
        } else {
            Text("This ticket has no code.")
        }
    }
}
```

In a CalderTheme app, `BarcodeGeneratorView` does this off the main thread and shows progress and errors for you.

See the [CalderUIKit reference](/docs/calder-swiftui/api/calder-uikit/documentation/calderuikit/).
