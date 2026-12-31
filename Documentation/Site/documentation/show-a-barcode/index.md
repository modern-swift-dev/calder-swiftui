---
title: "Show a barcode"
description: "Draw a QR, Code 128, or PDF417 code from a text."
group: Guides
order: 14
---

# Show a barcode

Use a barcode for a ticket, a membership card, or a link that another device reads. To read codes with the camera, see [Scanning and generating barcodes](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/barcodes/).

## In a SwiftUI view

`BarcodeGeneratorView`, in `CalderTheme`, makes the image off the main thread, and shows an error when it can't encode the text.

```swift
import CalderTheme
import CalderUIKit
import SwiftUI

struct TicketView: View {
    var body: some View {
        BarcodeGeneratorView(code: "TICKET-1042", type: .qr)
            .frame(width: 200, height: 200)
    }
}
```

![A QR code](qr.png)

![A Code 128 barcode](code128.png)

A code is black on white in dark mode too, so that scanners can read it. [Generate codes](/docs/calder-swiftui/api/calder-theme/documentation/caldertheme/barcodes/#Generate-codes) says how much room a code needs.

## As an image

`BarcodeGenerator`, in `CalderUIKit`, returns the image. Use it without `CalderTheme`, or when you need the image itself.

```swift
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

`createUIImage(barcode:)` returns a `UIImage` and does not exist on macOS, and `createCIImage(_:)` a `CIImage`. All three return `nil` when they can't encode the text. This sample makes the image each time that SwiftUI updates the view, so keep the result if the view changes often.

## Limits

- A QR code holds any text, as UTF-8. Code 128 and PDF417 need ASCII text.
- Both ways are available on every platform except watchOS.
