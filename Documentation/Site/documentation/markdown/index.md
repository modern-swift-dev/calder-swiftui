---
title: "Show Markdown"
description: "Render Markdown text in the colors of your theme."
group: Guides
order: 8
---

# Show Markdown

Use `MarkdownView` for text that comes from a server or a file: release notes, a help page, or a description.

```swift
import CalderTheme
import SwiftUI

struct ReleaseNotes: View {
    let notes = """
    ## What's new

    - **Faster** search
    - Support for `iPad`
    """

    var body: some View {
        ScrollView {
            MarkdownView(text: notes)
                .padding()
        }
    }
}
```

The text uses the text and primary colors of the theme, and grows with Dynamic Type. A single line break in the source stays a line break.

For other styles, use [MarkdownUI](/docs/swift-markdown-ui/), the package that `MarkdownView` uses. Depend on the [same fork as Calder](/docs/calder-swiftui/documentation/package-conflicts/).
