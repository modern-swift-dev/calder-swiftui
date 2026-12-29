#if os(iOS) || targetEnvironment(macCatalyst) || os(tvOS) || os(visionOS)
    import CalderUIKit
    import Foundation
    import Testing
    import UIKit

    @MainActor struct SceneStateRestorationTests {

        private final class CustomSceneDelegate: UIKitSceneDelegate {
            override func stateRestorationActivity(for _: UIScene) -> NSUserActivity? {
                NSUserActivity(activityType: "com.example.custom")
            }
        }

        @Test func `scene delegates return the activity passed to saveState`() throws {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
            let controller = UIViewController()
            window.rootViewController = controller
            window.isHidden = false
            defer { window.isHidden = true }
            let scene = try #require(controller.currentWindowScene())
            let delegates: [any UISceneDelegate] = [UIKitSceneDelegate(), SwiftUISceneDelegate()]

            controller.saveState(NSUserActivity(activityType: "com.example.state"))
            for delegate in delegates {
                #expect(delegate.stateRestorationActivity?(for: scene)?.activityType == "com.example.state")
            }

            controller.flushState()
            for delegate in delegates {
                #expect(delegate.stateRestorationActivity?(for: scene) == nil)
            }
        }

        @Test func `subclasses return their own activity`() throws {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
            let scene = try #require(window.windowScene)

            #expect(CustomSceneDelegate().stateRestorationActivity(for: scene)?.activityType == "com.example.custom")
        }
    }
#endif
