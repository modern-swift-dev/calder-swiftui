#if canImport(Darwin)
    #if os(iOS) || targetEnvironment(macCatalyst) || os(tvOS) || os(visionOS)
        import Foundation
        import UIKit

        public extension UIViewController {

            /// Sets the user activity of the current window scene, which state restoration can bring back.
            ///
            /// UIKit saves the activity that the scene's delegate returns from `stateRestorationActivity(for:)`.
            /// ``UIKitSceneDelegate`` and ``SwiftUISceneDelegate`` return this one, and pass it to
            /// `createRootViewController(_:)` or `createRootView(_:)` when the scene is created again, for example
            /// after the system ended the app. Any other scene delegate has to implement
            /// `stateRestorationActivity(for:)`, return `scene.userActivity` from it, and read
            /// `session.stateRestorationActivity` when the scene connects.
            ///
            /// This method does nothing while the view isn't in a window scene, such as in `viewDidLoad()`.
            ///
            /// Add the activity's type to `NSUserActivityTypes` in the app's `Info.plist`.
            /// - Parameter userActivity: The `NSUserActivity` to save. If `nil`, the current user activity will be cleared.
            func saveState(_ userActivity: NSUserActivity?) {
                currentWindowScene()?.userActivity = userActivity
            }

            /// Flushes (clears) the user activity from the current window scene.
            func flushState() {
                currentWindowScene()?.userActivity = nil
            }

        }
    #endif

#endif
