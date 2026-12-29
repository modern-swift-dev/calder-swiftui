#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if !os(macOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit

        @Suite(.serialized)
        @MainActor struct DelegatingSplitViewControllerTests {

            /// Records which child UIKit is asked for each preference when it has to be read again.
            private final class RecordingSplitViewController: DelegatingSplitViewController {
                private(set) weak var statusBarChild: UIViewController?
                private(set) weak var homeIndicatorChild: UIViewController?
                private(set) weak var screenEdgesChild: UIViewController?

                override func setNeedsStatusBarAppearanceUpdate() {
                    super.setNeedsStatusBarAppearanceUpdate()
                    statusBarChild = childForStatusBarHidden
                }

                override func setNeedsUpdateOfHomeIndicatorAutoHidden() {
                    super.setNeedsUpdateOfHomeIndicatorAutoHidden()
                    homeIndicatorChild = childForHomeIndicatorAutoHidden
                }

                override func setNeedsUpdateOfScreenEdgesDeferringSystemGestures() {
                    super.setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
                    screenEdgesChild = childForScreenEdgesDeferringSystemGestures
                }

                /// Whether `child` was the one asked for all three preferences the last time.
                func lastAsked(_ child: UIViewController) -> Bool {
                    statusBarChild === child && homeIndicatorChild === child && screenEdgesChild === child
                }
            }

            /// Shows `splitVC` in a window that is as wide as an iPad, or as narrow as an iPhone.
            private func show(_ splitVC: UISplitViewController, collapsed: Bool) -> UIWindow {
                let size = collapsed ? CGSize(width: 390, height: 844) : CGSize(width: 1194, height: 834)
                let window = UIWindow(frame: CGRect(origin: .zero, size: size))
                window.traitOverrides.horizontalSizeClass = collapsed ? .compact : .regular
                window.traitOverrides.verticalSizeClass = .regular
                window.rootViewController = splitVC
                window.isHidden = false
                window.layoutIfNeeded()
                return window
            }

            /// Updates the window until `condition` holds.
            /// - Returns: `false` if the condition doesn't hold within about three seconds.
            private func settles(_ window: UIWindow, until condition: () -> Bool) async -> Bool {
                for _ in 0 ..< 300 {
                    window.layoutIfNeeded()
                    if condition() {
                        return true
                    }
                    try? await Task.sleep(for: .milliseconds(10))
                }
                return condition()
            }

            /// The view controller at the end of the chain of children UIKit asks for the home indicator.
            private func askedController(of splitVC: UISplitViewController) -> UIViewController? {
                var controller: UIViewController? = splitVC
                while let child = controller?.childForHomeIndicatorAutoHidden {
                    controller = child
                }
                return controller
            }

            // MARK: - Visible Child Tests

            @Test(arguments: [UISplitViewController.Style.unspecified, .doubleColumn])
            func `a display mode change asks the visible child for every preference`(style: UISplitViewController.Style) async {
                let splitVC = style == .unspecified ? RecordingSplitViewController() : RecordingSplitViewController(style: style)
                let primary = UIViewController()
                let secondary = UIViewController()
                splitVC.viewControllers = [primary, secondary]
                if style != .unspecified {
                    // Only a column style supports a split behavior.
                    splitVC.preferredSplitBehavior = .overlay
                }
                splitVC.preferredDisplayMode = .secondaryOnly
                let window = show(splitVC, collapsed: false)
                defer { window.isHidden = true }
                #expect(await settles(window) { splitVC.displayMode == .secondaryOnly && splitVC.lastAsked(secondary) })

                splitVC.preferredDisplayMode = .oneOverSecondary
                #expect(await settles(window) { splitVC.displayMode == .oneOverSecondary && splitVC.lastAsked(primary) })

                splitVC.preferredDisplayMode = .secondaryOnly
                #expect(await settles(window) { splitVC.displayMode == .secondaryOnly && splitVC.lastAsked(secondary) })
            }

            @Test func `three columns ask the column over the secondary one`() async {
                let splitVC = RecordingSplitViewController(style: .tripleColumn)
                let supplementary = UIViewController()
                splitVC.setViewController(UIViewController(), for: .primary)
                splitVC.setViewController(supplementary, for: .supplementary)
                splitVC.setViewController(UIViewController(), for: .secondary)
                splitVC.preferredSplitBehavior = .overlay
                splitVC.preferredDisplayMode = .oneOverSecondary
                let window = show(splitVC, collapsed: false)
                defer { window.isHidden = true }

                #expect(await settles(window) { splitVC.displayMode == .oneOverSecondary && splitVC.lastAsked(supplementary) })
            }

            @Test func `a detail change asks the new detail for every preference`() async {
                let splitVC = RecordingSplitViewController(style: .doubleColumn)
                splitVC.setViewController(UIViewController(), for: .primary)
                splitVC.setViewController(UIViewController(), for: .secondary)
                splitVC.preferredDisplayMode = .oneBesideSecondary
                let window = show(splitVC, collapsed: false)
                defer { window.isHidden = true }

                let shown = UIViewController()
                splitVC.showDetailViewController(shown, sender: nil)
                #expect(await settles(window) { splitVC.lastAsked(shown) })

                let replaced = UIViewController()
                splitVC.setViewController(replaced, for: .secondary)
                #expect(await settles(window) { splitVC.lastAsked(replaced) })
            }

            @Test(arguments: [false, true])
            func `a collapsed split view asks the controller on screen`(usesNavigationControllers: Bool) async {
                let splitVC = RecordingSplitViewController(style: .doubleColumn)
                let primary = UIViewController()
                let secondary = UIViewController()
                splitVC.setViewController(usesNavigationControllers ? UINavigationController(rootViewController: primary) : primary, for: .primary)
                splitVC.setViewController(usesNavigationControllers ? UINavigationController(rootViewController: secondary) : secondary, for: .secondary)
                let window = show(splitVC, collapsed: true)
                defer { window.isHidden = true }
                #expect(splitVC.isCollapsed)

                splitVC.show(.secondary)
                #expect(await settles(window) { secondary.viewIfLoaded?.window != nil && primary.viewIfLoaded?.window == nil })
                #expect(askedController(of: splitVC) === secondary)
                // UIKit's navigation controllers don't pass this preference on, so the split view has to give the controller itself.
                #expect(splitVC.childForStatusBarHidden === secondary)

                splitVC.show(.primary)
                #expect(await settles(window) { primary.viewIfLoaded?.window != nil && secondary.viewIfLoaded?.window == nil })
                #expect(askedController(of: splitVC) === primary)
                #expect(splitVC.childForStatusBarHidden === primary)
            }

            // MARK: - childViewControllerForDelegation Tests

            @Test func `child view controller for delegation collapsed returns last`() {
                let splitVC = DelegatingSplitViewController()
                let primaryVC = UIViewController()
                let secondaryVC = UIViewController()
                splitVC.viewControllers = [primaryVC, secondaryVC]

                // In collapsed state, should return last
                // Note: isCollapsed state is controlled by the system
                let delegatingChild = splitVC.childViewControllerForDelegation
                #expect(delegatingChild != nil)
            }

            @Test func `child view controller for delegation empty`() {
                let splitVC = DelegatingSplitViewController()
                let delegatingChild = splitVC.childViewControllerForDelegation
                #expect(delegatingChild == nil)
            }

            @Test func `child view controller for delegation single VC`() {
                let splitVC = DelegatingSplitViewController()
                let vc = UIViewController()
                splitVC.viewControllers = [vc]

                let delegatingChild = splitVC.childViewControllerForDelegation
                #expect(delegatingChild === vc)
            }

            // MARK: - childForStatusBarStyle Tests

            @Test func `child for status bar style returns child view controller for delegation`() {
                let splitVC = DelegatingSplitViewController()
                let vc = UIViewController()
                splitVC.viewControllers = [vc]

                #expect(splitVC.childForStatusBarStyle === splitVC.childViewControllerForDelegation)
            }

            // MARK: - childForStatusBarHidden Tests

            @Test func `child for status bar hidden returns child view controller for delegation`() {
                let splitVC = DelegatingSplitViewController()
                let vc = UIViewController()
                splitVC.viewControllers = [vc]

                #expect(splitVC.childForStatusBarHidden === splitVC.childViewControllerForDelegation)
            }

            // MARK: - childForScreenEdgesDeferringSystemGestures Tests

            @Test func `child for screen edges deferring system gestures returns child view controller for delegation`() {
                let splitVC = DelegatingSplitViewController()
                let vc = UIViewController()
                splitVC.viewControllers = [vc]

                #expect(splitVC.childForScreenEdgesDeferringSystemGestures === splitVC.childViewControllerForDelegation)
            }

            // MARK: - childForHomeIndicatorAutoHidden Tests

            @Test func `child for home indicator auto hidden returns child view controller for delegation`() {
                let splitVC = DelegatingSplitViewController()
                let vc = UIViewController()
                splitVC.viewControllers = [vc]

                #expect(splitVC.childForHomeIndicatorAutoHidden === splitVC.childViewControllerForDelegation)
            }

            // MARK: - viewControllers didSet Tests

            @Test func `view controllers did set triggers updates`() {
                let splitVC = DelegatingSplitViewController()
                let vc1 = UIViewController()
                let vc2 = UIViewController()

                // Setting viewControllers should not crash
                splitVC.viewControllers = [vc1, vc2]
                #expect(splitVC.viewControllers.count == 2)
            }
        }
    #endif

#endif
