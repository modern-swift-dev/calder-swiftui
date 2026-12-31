---
title: "Write Auto Layout constraints"
description: "Pin, center, and size UIKit and AppKit views with short helpers."
group: Guides
order: 12
---

# Write Auto Layout constraints

In UIKit and AppKit code, `NSLayoutConstraint.activate` takes a builder. Each helper returns constraints, and the builder activates them together.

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

> The helpers don't change `translatesAutoresizingMaskIntoConstraints`. Set it to `false` yourself, as this sample does.

## Helpers for a view

A guide is a view or a layout guide, such as `safeAreaLayoutGuide`.

| Helper | Constraints |
| --- | --- |
| `pinned(to:margin:)` | The four edges |
| `pinnedHorizontally(to:margin:)` | The leading and trailing edges |
| `pinnedVertically(to:margin:)` | The top and bottom edges |
| `centered(on:)`, `centered(on:size:)` | The center, and a size if you pass one |
| `size(equals:)` | The width and height, from a number, a `CGSize`, or a guide |

## Helpers for an anchor

`eq`, `leq`, and `geq` compare one anchor with another: equal, at most, and at least. `eqAfter` and `eqBelow` use the standard spacing of the system.

The builder accepts `if` and `else`:

```swift
@MainActor func layOut(_ banner: UIView, in view: UIView, isWide: Bool) {
    NSLayoutConstraint.activate {
        banner.topAnchor.eqBelow(view.safeAreaLayoutGuide.topAnchor)
        if isWide {
            banner.widthAnchor.eq(400)
            banner.centerXAnchor.eq(view.centerXAnchor)
        } else {
            banner.pinnedHorizontally(to: view, margin: .spacingMedium)
        }
    }
}
```

## Spacing values

These constants of `CGFloat` also work in SwiftUI, for example as padding.

| Name | Points |
| --- | --- |
| `.xxxs` | 2 |
| `.xxs` | 4 |
| `.xs` | 8 |
| `.spacingSmall` | 12 |
| `.spacingMedium` | 16 |
| `.spacingLarge` | 24 |
| `.xl` | 32 |
| `.xxl` | 48 |
| `.xxxl` | 60 |
