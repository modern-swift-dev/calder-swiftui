---
title: "React to the keyboard"
description: "Know when the software keyboard is on the screen, and how large it is."
group: Guides
order: 11
---

# React to the keyboard

SwiftUI already moves lists, forms, and scroll views out of the way of the keyboard. Use the `keyboardObserver` environment value for the rest, such as a view that you hide while someone types. It is available on iOS and visionOS.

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

| Property | Value |
| --- | --- |
| `visible` | Whether the software keyboard is on the screen |
| `keyboardSize` | Its size, or zero while it is hidden |
| `isHardwareKeyboard` | Whether a hardware keyboard is connected |

The observer learns about the keyboard when it changes. If you first read `keyboardObserver` while the keyboard is up, `visible` is `false` until the next change. Read it in a view that appears before someone can type.

In UIKit, `UIScrollView.setupKeyboardAutoAdjustment(keepCentered:)` from `CalderUIKit` changes the insets of a scroll view with the keyboard. Keep the value that it returns: the insets go back when it is released.
