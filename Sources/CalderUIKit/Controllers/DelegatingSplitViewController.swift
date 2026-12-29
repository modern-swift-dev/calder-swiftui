#if canImport(Darwin)
    #if !os(macOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
        import UIKit

        /// A `UISplitViewController` subclass that delegates various appearance settings (status bar, home indicator,
        /// and system gestures) to a chosen child view controller based on its current display mode and collapse state.
        ///
        /// UIKit reads the settings again whenever ``childViewControllerForDelegation`` changes, such as after a change of
        /// the display mode, a column, or the detail.
        open class DelegatingSplitViewController: UISplitViewController {
            /// The child that was asked for the appearance settings the last time they were updated.
            private weak var lastChildForDelegation: UIViewController?

            /// The child view controller that is chosen to delegate appearance settings: the visible one.
            ///
            /// - In a collapsed state, it's the view controller on screen. That is the top view controller of the
            ///   innermost navigation controller UIKit shows the columns in, or the last view controller when there is none.
            /// - When the display mode is `.oneOverSecondary`, it's the column shown over the secondary one: the primary
            ///   column, or the supplementary column of a split view with three columns.
            /// - Otherwise, it's the last view controller (secondary).
            open var childViewControllerForDelegation: UIViewController? {
                if isCollapsed {
                    // Collapsing pushes the columns on the primary column's navigation controller, which UIKit creates for
                    // plain view controllers. A navigation controller around the split view itself doesn't count.
                    var child = viewControllers.last
                    if let navigationController = child?.navigationController, navigationController.splitViewController === self {
                        child = navigationController
                    }
                    // The other columns are pushed inside a navigation controller of their own, and a navigation controller
                    // doesn't pass on the status bar preference of its child.
                    while let topViewController = (child as? UINavigationController)?.topViewController {
                        child = topViewController
                    }
                    return child
                }

                if displayMode == .oneOverSecondary {
                    return viewControllers.dropLast().last ?? viewControllers.first
                }

                return viewControllers.last
            }

            /// The array of view controllers currently managed by the split view controller.
            /// Setting this property automatically triggers an update for status bar appearance, home indicator visibility,
            /// and screen edges deferring system gestures.
            override open var viewControllers: [UIViewController] {
                didSet {
                    updateAppearanceSettings()
                }
            }

            /// Updates the status bar, home indicator, and screen edges when another child became visible.
            /// Display mode, column, and detail changes all lay out the view.
            override open func viewDidLayoutSubviews() {
                super.viewDidLayoutSubviews()
                if childViewControllerForDelegation !== lastChildForDelegation {
                    updateAppearanceSettings()
                }
            }

            private func updateAppearanceSettings() {
                lastChildForDelegation = childViewControllerForDelegation
                setNeedsStatusBarAppearanceUpdate()
                setNeedsUpdateOfHomeIndicatorAutoHidden()
                setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
            }

            /// The child view controller that determines the preferred status bar style.
            override public var childForStatusBarStyle: UIViewController? {
                childViewControllerForDelegation
            }

            /// The child view controller that determines whether the status bar is hidden.
            override public var childForStatusBarHidden: UIViewController? {
                childViewControllerForDelegation
            }

            /// The child view controller that determines the preferred screen edges for deferring system gestures.
            override public var childForScreenEdgesDeferringSystemGestures: UIViewController? {
                childViewControllerForDelegation
            }

            /// The child view controller that determines whether the home indicator is automatically hidden.
            override public var childForHomeIndicatorAutoHidden: UIViewController? {
                childViewControllerForDelegation
            }
        }
    #endif

#endif
