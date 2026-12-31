# Behavior changes and migration

Adapt code that relies on helper behavior that changed, and move to renamed declarations.

## Overview

The [changelog](https://github.com/modern-swift-dev/calder-swiftui/blob/main/CHANGELOG.md) lists
the changes in each release across all Calder modules.

### Color alpha

`UIColor.alphaComponent()` is now the property `UIColor.alphaComponent`, matching `NSColor.alphaComponent`. Swift can't declare a method and a property with the same name, so the method couldn't stay as a deprecated alias; drop the parentheses at call sites.

### Hex colors

`UIColor` and `NSColor` `init(rgb:alpha:)`, `init(rgba:)`, `init(hsv:alpha:)`, and `init(hsva:)` return `nil` for strings with non-hexadecimal digits or the wrong number of digits instead of producing black or white. Accepted strings have an optional `#`, `0x`, or `0X` prefix and no whitespace. Hex output rounds each channel and clamps wide-gamut values, and `brighten` and `dim` keep the color's alpha.

### Derived colors

`lighten`, `darken`, `blend`, `brighten`, and `dim` on `UIColor` and `NSColor` return a dynamic color when a source color is dynamic, so the result follows the appearance instead of keeping the one it was created in. Read its components in the appearance you need, for example with `resolvedColor(with:)`. Two dynamic colors created by separate calls aren't equal, even with the same arguments; keep the color if you compare it. Colors derived from fixed colors are fixed and compare equal as before.

`lighten` and `darken` keep the color's alpha. They used to blend it towards the opaque white or black, so a clear color became visible. To keep that result, blend with the color yourself, for example `color.blend(with: .black, intensity: 0.15)`. All five methods keep wide-gamut colors, such as Display P3 colors, instead of clipping them to sRGB, and return the same color for an amount of `0`. `brighten` doesn't raise the brightness above `1`, and its amount and that of `dim` are relative: the brightness is multiplied by `1 + amount` or `1 - amount`.

A pattern color, such as `UIColor(patternImage:)`, has no components to blend, so these methods return it unchanged. On iOS they used to return a blend of transparent black, and on macOS they crashed. `toRGBA(_:)` and `toHSVA(_:)` format it as black with the pattern's opacity instead of transparent black, and `UIColor.alphaComponent` returns that opacity instead of `0`.

### Maps and location

`MapClusteringController.clusterize(newAnnotations:removedAnnotations:clusterOnlyIfMoreThan:completion:)` now clusters only when there are *more than* `clusterOnlyIfMoreThan` annotations, as the parameter name says. It previously clustered at that count or above, so the default of `20` now starts clustering at 21 annotations. Pass one less to keep the previous threshold.

Clustering requests now finish their map updates in submission order. Consecutive requests observe all changes made by preceding requests.

`MapClusteringController` now honors an explicitly supplied `minLongitudeDeltaToCluster`; omit the argument to retain the device-dependent default.

`MapClusteringController.mapViewRegionDidChange(completion:)` now clusters with the `clusterOnlyIfMoreThan` last passed to `clusterize`, and always re-clusters when the visible longitude span crosses `minLongitudeDeltaToCluster`. `longitudeDeltaDiffToleranceFactor` is now a fraction of the visible span instead of degrees. If you pass your own value, divide it by the span you chose it for; the default stays `0.015`, now 1.5% of the span. While several region changes wait for an earlier request, only the last one re-clusters; each completion is still called.

A clustering pass now changes only what it has to. Annotations that are already displayed, and clusters whose members and coordinate are the same, stay on the map and stay selected. Submitting a displayed instance again in `newAnnotations` therefore no longer recreates its view: after changing its data, update its view yourself, or make the `coordinate`, `title`, and `subtitle` that MapKit observes key-value observable. The controller also calls `update()` on a cluster it keeps, and applies changes while the map has no superview.

`MapClusteringController.clusterize(newAnnotations:removedAnnotations:clusterOnlyIfMoreThan:completion:)` and `mapViewRegionDidChange(completion:)` now call their completion exactly once on every path, including when the map has been released, when there is nothing to cluster, and when a region change does not require re-clustering. Completions run on the main actor after previously submitted requests.

The `center()` helpers on sequences of coordinates, locations, and annotations now return the spherical mean instead of the bounding-box midpoint, so centers across the antimeridian are correct. Results for other inputs shift slightly toward where the points are concentrated. Empty sequences, and sequences whose mean is undefined such as two antipodal points, now return `kCLLocationCoordinate2DInvalid` instead of `(0, 0)`; check the result with `CLLocationCoordinate2DIsValid(_:)`.

The `coordinateRegion(padding:)` helpers now size each axis independently: the latitude delta spans the latitudes and the longitude delta spans the longitudes, each extended by `padding`. They previously produced a square region sized by the larger axis. Empty sequences now return `MKCoordinateRegion()`, which has a zero center and a zero span, instead of a region spanning the whole globe.

`CLLocationCoordinate2D.distanceInMeters(from:)` now scales longitude differences by the cosine of the mean latitude, so it matches `CLLocation.distance(from:)` for short distances. East-west distances away from the equator are shorter than before, which makes `isNear(_:thresholdInMeters:)` match more coordinates at high latitudes.

The `MKMapView` overlay insertion helpers now keep overlays in the order given instead of reversing them. Type-based helpers find the overlay type within the requested level rather than across all levels, and the `above:` variants insert above the last matching overlay instead of below it.

The `coordinateRegion(padding:)` helpers now choose the smallest longitude span that covers every coordinate, so coordinates either side of the antimeridian, such as `179°` and `-179°`, give a `2°` span centred on `180°` instead of a `358°` span centred on `0°`. They also clamp the padded latitudes to the poles and the spans to `180°` and `360°`, so large paddings no longer produce a region MapKit rejects as invalid. `CLLocationCoordinate2D.distance(from:)` and `isNear(_:threshold:)` now measure the longitude difference the shorter way around the globe, so coordinates across the antimeridian are close.

The `coordinateRegion(padding:)` and `centerAndZoomOn...` helpers now skip coordinates that fail `CLLocationCoordinate2DIsValid(_:)`, including longitudes beyond `±180°`, which used to be wrapped around the globe. When no coordinate is valid, the region is `MKCoordinateRegion()` and the centering helpers do nothing.

`boundingRect()` on a sequence of overlays now returns the narrowest rectangle that covers them. For overlays on both sides of the 180th meridian it extends past the meridian, so its `maxX` can be larger than the world's width; MapKit accepts such a rectangle. Other overlays give the same rectangle as before.

`MKMapView.firstIndexOf(overlayType:)` and `lastIndexOf(overlayType:)` are now `firstIndexOf(overlayType:level:)` and `lastIndexOf(overlayType:level:)`. They return the index within the given `MKOverlayLevel`, the same numbering `insertOverlay(_:at:level:)` uses, as an `Int?`. When no overlay of the type exists in the level they return `nil` instead of `0` and `Int.max`, so use optional handling, for example `(mapView.lastIndexOf(overlayType: Route.self, level: .aboveRoads).map { $0 + 1 }) ?? 0`, instead of adding to the result.

### Auto Layout

The system-spacing anchor helpers (`eqAfter`, `leqAfter`, `geqAfter`, `eqBelow`, `leqBelow`, and `geqBelow`) default `multiplier` to `1`, producing one system spacing. Pass `multiplier: 0` to keep the previous zero spacing.

On macOS, `NSView` and `NSLayoutGuide` now conform to `Pinnable`, `NSView` conforms to `MultiConstrainable`, and `NSLayoutConstraint.with(priority:)` takes an `NSLayoutConstraint.Priority`. The `MultiConstrainable` helpers are now default implementations shared by `UIView` and `NSView`, so their behavior is identical on every platform.

### View controllers and scenes

A child transition with no previous child now inserts the new child into the supplied container and pins it to that container, matching subsequent transitions.

Child view controller helpers send each containment callback once, in the order UIKit documents. `transition(fromChild:toNewChild:inContainerView:duration:delay:completion:)` and `fadeOut(duration:delay:completion:)` remove the outgoing view controller before calling `completion`. `UIViewController.CompletionHandler` is now `@MainActor () -> Void` instead of `@Sendable () -> Void`.

`SwiftUISceneDelegate.createRootView(_:)` now returns `AnyView`, so subclasses can override it to supply their root view; wrap the view in `AnyView`. The default root view is SwiftUI's `EmptyView`.

`SelfSizingWebView` is now `open` and its `intrinsicContentSize` is overridable. `UIKitSceneDelegate.scene(_:willConnectTo:options:)` and `SwiftUISceneDelegate.scene(_:willConnectTo:options:)` are now `open`, so a subclass in another module can override them; call `super` to keep the default window setup. No changes are needed for existing code.

`UIKitSceneDelegate` and `SwiftUISceneDelegate` now implement `stateRestorationActivity(for:)`, which returns the scene's `userActivity`, so UIKit saves the activity you pass to `saveState(_:)`. If your subclass already implements that method, add `override`. `createRootViewController(_:)` and `createRootView(_:)` can now receive this activity after a relaunch, so check its `activityType` if you also handle other activities. To save no state, override the method and return `nil`.

The `UIApplication` scene and window lookups (`session(for:)`, `scene(for:)`, `windowScene(for:)`, `window(for:)`, `windows(for:)`, `keyWindow(for:)`, `keyWindows(for:)`, `topMostPresentedViewController(for:)`, and their plural forms) now search every scene in the requested activation state, such as both scenes of an iPad Split View, instead of one scene picked from an unordered set. Scenes that hold a key window come first, so `window(for:)` and `keyWindow(for:)` return the key window when any scene has one. The lookups read the application they are called on rather than `UIApplication.shared`.

Since every scene can have a key window, the scene with the active appearance now comes before the others. When you have a view, its own scene, `view.window?.windowScene`, is still the safer choice.

When a second `transition(fromChild:toNewChild:inContainerView:duration:delay:completion:)` starts away from a child that an earlier, unfinished transition is still adding, that child now receives `willMove(toParent:)` with `nil` and later `didMove(toParent:)` with `nil`, without the `didMove(toParent:)` for the first transition that used to follow `willMove(toParent: nil)`. Code that reacted to that late callback no longer sees it.

Transitions and fades of child view controllers can overlap, and the child requested last stays. Bringing back a child that is still leaving with one of them sends it `willMove(toParent:)` and `didMove(toParent:)` with the parent, without a `didMove(toParent:)` with `nil`, because it never left. `transition(fromChild:toNewChild:inContainerView:duration:delay:completion:)` calls `completion` before it returns when both children are the same; it used to skip it. Once a transition or fade has removed a child, its view has the opacity it had before instead of `0`, so remove code that resets it.

`fadeIn(in:duration:delay:completion:)` now pins the view to the parent's view. If you add your own constraints to place the view, they conflict with these: call `addChildViewController(_:toContainerView:)` and animate the view's `alpha` instead.

`DelegatingSplitViewController.childViewControllerForDelegation` is now the visible child in two more cases. When the split view is collapsed, it's the top view controller of the navigation controller UIKit shows the columns in, not always the primary column. In the `.oneOverSecondary` display mode of a split view with three columns, it's the supplementary column, not the hidden primary one. The class also overrides `viewDidLayoutSubviews()`; a subclass that overrides it has to call `super`.

### Application helpers

`UIApplication.suspendApplication()` and `UIApplication.exitApplication(_:code:)` are deprecated. `suspendApplication()` no longer sends a private selector and does nothing. `exitApplication(_:code:)` waits without blocking the main thread and no longer suspends the app before exiting. Apps should let the user leave instead of suspending or terminating themselves.

`UIApplication.buildNumber` is deprecated. It's an `Int64`, so it is 0 for a build with several parts, such as "1.2.3". Use `buildVersion`, which returns the text of `CFBundleVersion`. If your builds are single integers and you need a number, use `Int64(UIApplication.shared.buildVersion)`.

`UIDevice.isCar` is deprecated. `UIDevice.current.userInterfaceIdiom` never reports `.carPlay`, so the property was always `false`. Check `traitCollection.userInterfaceIdiom == .carPlay` on a view controller or screen in the CarPlay scene instead.

`UIApplication.appInterfaceOrientation()` now falls back to the orientation of any connected window scene when no scene is foreground-active, such as during launch, and returns `.unknown` instead of `.portrait` when there is no window scene. A visible inactive scene, such as behind Control Center, comes before one in the background.

### Tables and collections

`UITableView.indexPathForLastRow(inSection:)`, `UICollectionView.indexPathForLastItem(inSection:)`, `indexPathForLastRow`, and `indexPathForLastItem` return `nil` for empty or out-of-range sections instead of row or item 0. `UITableView.safeScrollToRow(at:at:animated:)` ignores negative indices.

`UICollectionView.lastSection` now returns `Int?`, like `UITableView.lastSection`: it is `nil` when the collection view has no sections instead of `0`. Unwrap it, for example `if let section = collectionView.lastSection`, or use `indexPathForLastItem` and `indexPathForLastItem(inSection:)`, which already return `nil` for empty sections.

`UITableView.registerReusableCell(type:)` and `dequeueReusableCell(type:for:)` now use the full class name, `String(reflecting: type)`, as the reuse identifier, so nested classes with the same short name no longer replace each other. If you dequeue these cells with the short name yourself, for example `dequeueReusableCell(withIdentifier: "Cell", for: indexPath)`, UIKit no longer finds them: call `dequeueReusableCell(type:for:)`, or register the class with your own identifier. Cells you register yourself aren't affected.

The `reload(at:animated:duration:options:completion:)` methods of `UITableView` and `UICollectionView` now call `completion` with `true` when `animated` is `false`, before they return. It used to be ignored, so remove code that does the same work after such a call.

### Image picking

`UIViewController.openImagePicker(sender:allowEditing:canPickFromLibrary:buttonFileText:buttonCameraText:buttonCancelText:)` was removed. Its replacement, `pickImages(source:limit:)`, is `async throws` and returns the images directly, so the presenting view controller no longer conforms to `UIImagePickerControllerDelegate` and `UINavigationControllerDelegate`. The photo library now uses `PHPickerViewController`, which needs no photo-library permission and supports picking several images; the camera still uses `UIImagePickerController` and needs an `NSCameraUsageDescription`. The old method also showed an action sheet to choose between the camera and the library; the new one takes the source as an argument, so show your own choice first, and the editing option is gone.

<!-- not compiled: this method was removed -->

```swift
// Before
openImagePicker(
    sender: button,
    canPickFromLibrary: true,
    buttonFileText: "Choose from Library",
    buttonCameraText: "Take Photo",
    buttonCancelText: "Cancel"
)
// Handle the result in imagePickerController(_:didFinishPickingMediaWithInfo:)
```

```swift
// After
import CalderUIKit
import UIKit

final class AttachmentViewController: UIViewController {
    func addPhotos() async throws {
        do {
            let images = try await pickImages(source: .photoLibrary, limit: 3)
            // `images` is empty when the user cancels.
            print(images.count)
        } catch ImagePickerError.sourceUnavailable {
            // For example, the camera on a simulator.
        }
    }
}
```

Pass `limit: 0` for no limit. The call throws `ImagePickerError.alreadyPresenting` instead of silently doing nothing when the view controller is already presenting another view controller.

The call also ends when the picker goes away without the user's doing, for example when your code dismisses it at sign-out: it returns an empty array, as if the user had cancelled. It throws `ImagePickerError.cannotPresent` when the view controller's view isn't in a window. Both used to wait forever. If you `switch` over `ImagePickerError` without a `default`, handle the new case.

### Views

`UIView.setViewGradient(startLocation:startPoint:startColor:endLocation:endPoint:endColor:type:)` now hosts its gradient in a single non-interactive subview at index 0 that resizes with the view. Repeated calls reconfigure that gradient instead of stacking layers. The method no longer sets `masksToBounds` on the view, so shadows are no longer clipped; the gradient clips itself using the view's corner radius at the time of the call.

`UIScrollView.setupKeyboardAutoAdjustment(keepCentered:)` now applies the content insets synchronously when the keyboard notification arrives. It previously hopped to the main run loop's default mode, so the insets waited while the scroll view tracked a touch, such as during interactive keyboard dismissal. The returned `AnyCancellable` is active as soon as the method returns.

The same method now gives your insets back when the keyboard hides, and when the `AnyCancellable` is cancelled or released, so remove code that resets them. The bottom inset no longer includes the safe area that UIKit adds itself. With `keepCentered: true`, the centred position replaces the top inset only while the keyboard is shown; to keep the content centred without the keyboard too, call `adjustInset(toCenterVertically: 0)` before the setup and after layout changes. That method now centres the content in the safe area, so remove any correction for the safe area from your own code, or set `contentInsetAdjustmentBehavior` to `.never` to centre in the whole view.

`UIView.isLayoutRtL` is now the view's effective layout direction. In a right-to-left app it used to be `true` for every view; it's now `false` for views with the `.playback`, `.spatial`, or `.forceLeftToRight` semantic attribute, and for views whose traits override the direction. To read the direction of the app, use `UIApplication.shared.userInterfaceLayoutDirection`.

`UIView.takeScreenshot()` now has the size of the view's `bounds` instead of its `frame`, which differ only for a view with a `transform`. A view scaled by 2 gives an image with its original size and whole content, instead of one twice as large with the content in a corner. The image of a scrolled view shows what is on screen, so remove code that resets the scroll position first.

`UIView.setViewGradient(startLocation:startPoint:startColor:endLocation:endPoint:endColor:type:)` resolves dynamic colors with the view's traits, and again when its appearance changes, so you no longer need to call it again after a switch to dark mode. To keep a gradient in one appearance, pass colors from `resolvedColor(with:)`.

`UIFont.scaledSystemFont(ofSize:weight:traits:compatibleWith:)` and `UIFont.scaledFont(base:traits:compatibleWith:)` now add `traits` to those of the font. They used to replace them, so semibold and heavier fonts lost their weight. Text that asked for both a weight and a trait becomes heavier and can take more room; ask for `.regular` to keep the previous look.

### Geometry and drawing

The `CGRect` corner, mid-edge, and `center` helpers now account for the rectangle's origin. `topLeft` returns `(minX, minY)` instead of `.zero`, `topRight` and `bottomLeft` use `minY` and `minX`, and `center` returns `(midX, midY)` instead of `(minX, midY)`.

`CGContext.drawText(text:rect:font:color:)` now draws into the receiving context instead of the current UIKit or AppKit graphics context. It also no longer mirrors the text in a context rotated by more than 90 degrees; remove any transform that corrected this.

`CGContext.drawStar(rect:color:nbPoint:)` now centres the star in `rect`, sizes it to the shorter side, and draws a star with `nbPoint` tips for both odd and even counts. `CGContext.drawSquare(frame:fillColor:strokeWidth:strokeColor:)` now fills before stroking, so the whole stroke is visible.

The `CGContext` drawing helpers and the `CalderPlatformColor` and `CalderPlatformFont` type aliases, which resolve to `UIColor` and `UIFont`, are now also available on visionOS and watchOS.

### Images

`UIImage.resize(_:_:_:)` now scales the whole image to the target size when the aspect ratio is not kept, instead of cropping it. `resize(_:_:_:)` and `resizeToFit(_:_:)` account for orientation overrides that swap width and height, and render with `UIGraphicsImageRenderer` at the preferred format scale instead of `UIScreen.main.scale`.

`ColorRanges(_:_:)` and `ColorRanges(_:_:_:)` now convert color components to the 0–255 scale used by `ColorRange`, so `fuzz` is likewise expressed on the 0–255 scale. They also normalize each component range when the two colors are not ordered instead of crashing. `UIImage.withColorMasked(_:_:)` now masks images that have an alpha channel instead of returning `nil`.

`UIImage.withColorMasked(_:_:)` now leaves the pixels that don't match unchanged, and matching pixels keep their opacity. Translucent pixels are compared by their own color instead of how they look on black, so translucent white now matches white. The bounds of the ranges are rounded to whole numbers before the comparison. `withColorMasked(_:_:)` and `withNoAlphaChannel()` return an image with the scale of the original instead of the main screen's scale.

A vertical `UIImage.tintGradient(colors:vertical:)` now starts at the top instead of the bottom. Reverse `colors` to keep the previous direction. `UIImage.tint(_:)` now returns an image with the scale of the original instead of the main screen's scale, so its pixel size no longer depends on the device. Both draw the image as it is displayed, with its orientation applied.

`UIImage.base64URLJpg()` now encodes JPEG data (at compression quality `1.0`) instead of labelling PNG data as `image/jpeg`. `base64URLPng()` and `base64URLJpg()` no longer insert line breaks into the Base64 payload. `base64()` and `base64String()` are unchanged and still wrap at 64 characters.

`CIImage.writePNG(uiImage:)` and `CIImage.writeJpeg(uiImage:compression:)` now throw `CIImage.WriteError.encodingFailed` when the image cannot be encoded, instead of returning a URL to a file that was never written.

The other `CIImage` writers follow the same rule. `writePNG(data:)`, `writePNG(image:metadata:)`, `writePNG(image:)`, `writeJpeg(data:compression:)`, `writeJpeg(image:metadata:compression:)`, `writeJpeg(image:compression:)`, and the `writeHeif` family return a non-optional `URL` and throw `CIImage.WriteError.encodingFailed` instead of returning `nil`, and the `writeHeif` functions now `throw` instead of logging and returning `nil`. Replace `if let url = try CIImage.writePNG(data: data)` with `let url = try CIImage.writePNG(data: data)`, and `CIImage.writeHeif(...)` calls with `try CIImage.writeHeif(...)`. `CIImage.WriteError` is now available on macOS as well. The `toHeif` and `toJpeg` conversions still return optional `Data`.

The `CIImage` helpers that accept a `UIImage` and metadata now apply the orientation of the image to its pixels and ignore an orientation in the metadata. If you passed an orientation to correct an image, set it on the `UIImage` instead. They and the HEIF helpers now also export images backed by a `CIImage`.

The `CIImage` PNG conversions and writers produce 8 bits per channel instead of 16. To keep the extra precision of a deeper image, render it with `CIContext` directly.

The `CIImage` PNG, JPEG, and HEIF conversions and writers now encode in the RGB color space of the image instead of always in sRGB, so a Display P3 photo gives a Display P3 file. Images without an RGB color space or a color profile, including most results of Core Image filters, are still encoded in sRGB. To encode in another color space, use `CIContext` directly. JPEG conversions of data and of `CIImage` now put transparent areas on white instead of black, like those of `UIImage`. `UIImage.resize(_:_:_:)` and `resizeToFit(_:_:)` still reduce colors to sRGB.

`UIColor.asImage(_:)`, `asSquare(_:)`, `asCircle(_:)`, and `asOval(_:)` now render with `UIGraphicsImageRenderer`, so the images use the renderer format's scale (the main screen scale) instead of scale 1 and a zero size returns an empty image instead of asserting. `asOval(_:centered:)` is now `asOval(_:)`: the `centered` parameter was removed because the default `true` centred the path on the origin and drew only its bottom-right quarter. The oval now fills the whole image. `UIImage.tintGradient(colors:vertical:)` keeps the source image's scale and returns an empty image for an empty size.

`UIImage.resizeToFit(_:_:)` now resizes images without a `CGImage`, such as those created from a `CIImage`, instead of silently returning the receiver. Like `resize(_:_:_:)`, it ignores the `orientation` argument for those images.

The `UIImage` thumbnail helpers `init(data:thumbnailSize:)`, `resize(_:_:_:)`, `resizeToFit(_:_:)`, and `scaledCopy(_:_:)` are now also available on visionOS.

`UIImage(data:thumbnailSize:)` now returns `nil` for a size whose longer side is below one pixel instead of decoding the full-size image. Create the thumbnail once the view has its size.

`AVAsset.thumbnail(url:at:)` and `thumbnailData(url:at:)` now decode the exact frame, which takes longer than returning the nearest keyframe when the video has few of them. They throw a `CancellationError`, not a `ThumbnailError`, when the task is cancelled.

### Barcodes

`BarcodeGenerator.qr` encodes payloads as UTF-8, so non-ASCII text such as "Café" produces a QR code. Code 128 and PDF417 barcodes still require ASCII payloads and return `nil` otherwise.

Generated barcodes use whole-number scale factors with nearest-neighbour sampling, and `BarcodeGenerator.createImage(barcode:quietSpace:)` returns an image with interpolation disabled so bars stay sharp at 2x and 3x. Code 128 barcodes now scale by 2 instead of 1.5, so they are wider than before.

### Notifications

`UserNotificationService` and `UserNotificationServiceDelegate` are main-actor isolated. Access service state and implement delegate methods on the main actor; background callers must hop to that actor. System notification callbacks automatically deliver to the delegate on the main actor.

Notification callbacks complete even when the service's weak delegate has been released or cleared. Foreground notifications use no presentation options in that case.

`UserNotificationService.didRegisterForRemoteNotifications()` now replaces the service's subscriptions each time it runs, so overrides or callers that run it again no longer receive each notification twice, and it subscribes before returning. The service checks the notification permissions when the app becomes active and no longer also on `willEnterForegroundNotification`, so a foreground transition triggers one check instead of two.

`UserNotificationService` and `UserNotificationServiceDelegate` are now also available on visionOS, in addition to iOS and Mac Catalyst.

### Web content

`UIContentSizeCategory.adjust(webView:)` now scales web text with the category. It sets `-webkit-text-size-adjust` to the body text style's size for the category relative to its size at `large`, such as `124%` for `extraExtraLarge`, instead of always `100%`. WebKit ignores that style in desktop content mode, the default on iPad, so there the method sets the body's `zoom` style instead, which also scales images. To scale only the text on iPad, set the web view configuration's `defaultWebpagePreferences.preferredContentMode` to `.mobile`.

The static `WKWebView.clearCaches()` clears the default website data store, the shared cookie storage, and the shared URL cache. It no longer clears a newly created non-persistent data store, which had no effect. To clear the data of a web view that uses its own data store, call the new instance method `clearCaches()` on that web view. Both methods now really remove the responses in the shared URL cache, and return only once they are gone; `URLSession.shared` opens new connections afterwards.

`SelfSizingWebView` takes its height from the page's document instead of its scroll view's content size, so it also shrinks with its content, and `lastContentSize` can be shorter than `scrollView.contentSize`. To measure the document, it adds a user script and a message handler, in their own content world, to the configuration's `userContentController`. If you call `removeAllUserScripts()` on that controller, the view goes back to the scroll view's content size for the pages it loads next, and no longer shrinks. A page whose height grows with the view's, such as one with a `100vh` block and a footer, settles after a few updates; the part that doesn't fit scrolls inside the view.

### Capture devices

The `AVCaptureDevice` access helpers `requestAccessFor(type:)`, `requestAccessForVideo()`, and `requestPermissionForAudio()` are now also available on macOS, in addition to iOS. A macOS app still needs the matching usage description in its `Info.plist` and the camera or microphone entitlement when sandboxed.

### Concurrency

CalderUIKit no longer declares retroactive `Sendable` conformances for `UNUserNotificationCenter`, `UNNotificationSettings`, `WKWebsiteDataStore`, or `WKHTTPCookieStore`. Code that relied on them must keep these values in one isolation domain; the WebKit types are main-actor isolated. `UNUserNotificationCenter.settings` now reads the settings of the center it is called on instead of always using `UNUserNotificationCenter.current()`.

### Migrating to the new names

Names that collide with Apple APIs or other libraries were replaced. The old names remain
deprecated, so existing code keeps compiling with a deprecation warning and an Xcode fix-it.
The deprecated names will be removed in the next major version.

| Deprecated name | Replacement | Reason |
| --- | --- | --- |
| `UINavigationController.topViewController()` | `lastViewController()` | Easy to confuse with UIKit's `topViewController` property. |
| `CGFloat.small`, `.medium`, `.large` | `.spacingSmall`, `.spacingMedium`, `.spacingLarge` | Generic names that other APIs also use. The values are unchanged: 12, 16, and 24. |
| `NSUIColor`, `NSUIFont` | `CalderPlatformColor`, `CalderPlatformFont` | Other libraries, such as DGCharts, declare the same public type aliases. |
| `debugDescription` on `CGFloat`, `CGPoint`, `CGSize`, and `CGRect` | `labeledDebugDescription` | Collides with the `CustomDebugStringConvertible` requirement, which Core Graphics already implements for `CGPoint`, `CGSize`, and `CGRect`. |
| `verticallyCentered(on:)`, `verticallyCentered(on:margin:)`, `verticallyCentered(on:topMargin:bottomMargin:)` | `pinnedVertically(to:)`, `pinnedVertically(to:margin:)`, `pinnedVertically(to:topMargin:bottomMargin:)` | They pin the top and bottom edges to the guide, which fills its height; they never centred the view. |
| `horizontallyCentered(on:)`, `horizontallyCentered(on:margin:)`, `horizontallyCentered(on:leadingMargin:trailingMargin:)` | `pinnedHorizontally(to:)`, `pinnedHorizontally(to:margin:)`, `pinnedHorizontally(to:leadingMargin:trailingMargin:)` | They pin the leading and trailing edges to the guide, which fills its width; they never centred the view. To centre a view, use `centered(on:)`. |
| `AVCaptureDevice.requestPermissionForAudio()` | `requestAccessForAudio()` | Matches `requestAccessForVideo()` and `requestAccessFor(type:)`. |
| `Radians` | `Double` | A public type alias named `Radians` in the global namespace can collide with other libraries. `getHeadingInRadians(fromHere:)` returns `Double`. |
| `UIApplication.isSimulator`, `UIApplication.isMacCatalyst` | `UIDevice.isSimulator`, `UIDevice.isCatalyst` | The same checks were available on two types. `UIDevice`'s static properties don't need an application instance. |

`CGPoint`, `CGSize`, and `CGRect` already have a `debugDescription` from Core Graphics. While the
deprecated members exist, a direct `debugDescription` call on these types is ambiguous in code that
also imports Core Graphics, so use `labeledDebugDescription` for the labeled format.
`labeledDebugDescription` now ends with a closing parenthesis, such as `CGPoint(x: 1.0, y: 2.0)`.
