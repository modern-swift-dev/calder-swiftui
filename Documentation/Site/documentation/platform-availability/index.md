---
title: "Platform availability"
description: "The parts of Calder that don't exist on every platform."
group: Reference
order: 1
---

# Platform availability

Most of Calder works on every platform that the [overview](/docs/calder-swiftui/) lists. These parts don't. "iOS" includes iPadOS.

The API reference on this site is built for macOS, so it doesn't list the parts that macOS lacks.

## CalderTheme

| Component | Available on |
| --- | --- |
| `BarcodeScanner` | iOS, Mac Catalyst |
| `BarcodeSelector` | iOS |
| `BarcodeGeneratorView` | All except watchOS |
| `FormDatePicker` | All except tvOS |
| `TextView` | All except tvOS and watchOS |
| `AttributedTextView` | All except tvOS and watchOS. Needs iOS 26 or macOS 26 |
| `InputNumber` for a `Double` | iOS, Mac Catalyst, tvOS, visionOS |
| `ThemedDisclosureGroupStyle` | All except tvOS and watchOS |
| `ToolbarMenu`, `ToolbarTitle` | All except watchOS |

## CalderSwiftUI

| Part | Available on |
| --- | --- |
| `KeyboardObserver`, `keyboardObserver` | iOS, Mac Catalyst, visionOS |

## CalderUIKit

| Part | Available on |
| --- | --- |
| Auto Layout helpers | All except watchOS |
| `BarcodeGenerator` | All except watchOS |
| `pickImages(source:limit:)` | iOS, Mac Catalyst |
| `SelfSizingWebView`, `UserNotificationService` | iOS, Mac Catalyst, visionOS |
| Extensions of `AVCaptureDevice` | iOS, Mac Catalyst, macOS |
| Extensions of `UIImage`, and `createUIImage(barcode:)` | iOS, Mac Catalyst, tvOS, visionOS |
| `ContainerViewController`, and the delegating navigation, split view, and tab bar controllers | iOS, Mac Catalyst |
| Extensions of UIKit views, view controllers, and scenes | iOS, Mac Catalyst, tvOS, visionOS |
| `MapClusteringController` | iOS, Mac Catalyst, tvOS, visionOS |

`CalderStdLib` is the same on every platform.
