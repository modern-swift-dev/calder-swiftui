---
title: "Pick photos or take one"
description: "Present the photo picker or the camera from a view controller, and await the images."
group: Guides
order: 13
---

# Pick photos or take one

On iOS, `pickImages(source:limit:)` presents the picker of the system from a view controller and returns the images. You don't write a delegate.

```swift
import CalderUIKit
import UIKit

final class AttachmentViewController: UIViewController {
    private(set) var thumbnails: [UIImage] = []

    func addPhotos() {
        Task {
            do {
                let images = try await pickImages(
                    source: .photoLibrary,
                    limit: 3
                )
                // The longer side of each copy is 200 points.
                thumbnails = images.map { $0.resizeToFit(200) }
            } catch {
                print("Could not pick photos: \(error.localizedDescription)")
            }
        }
    }
}
```

The images are in the order in which the user picked them. The array is empty when the user cancels, or when your code dismisses the picker.

## Photo library or camera

| Source | Returns | Needs |
| --- | --- | --- |
| `.photoLibrary` | Up to `limit` images. The default limit is 1, and 0 means no limit | Nothing: the picker runs without photo library permission |
| `.camera` | One photo | `NSCameraUsageDescription` in your `Info.plist` |

## Handle errors

```swift
func message(for error: ImagePickerError) -> String {
    switch error {
        case .sourceUnavailable:
            "This device has no camera."
        case .alreadyPresenting:
            "Another screen is open."
        case .cannotPresent:
            "The view controller is not on the screen."
    }
}
```

`pickImages` can also throw the error from loading an image.
