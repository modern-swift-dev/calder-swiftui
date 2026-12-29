#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)

        import Foundation
        import ObjectiveC
        import UIKit

        public extension UIViewController {
            /// A completion handler called on the main actor after an animated containment change finishes.
            typealias CompletionHandler = @MainActor () -> Void

            /// Helper method to add a `UIViewController` as a child view controller to a specified container view.
            ///
            /// The child receives `willMove(toParent:)` once, from `addChild(_:)`, before its view is added,
            /// and `didMove(toParent:)` once after its view is in the container.
            ///
            /// Adding a child that a transition or fade is still removing cancels that removal: the child stays in this
            /// view controller, with the opacity it had before it started to fade.
            /// - Parameters:
            ///   - child: The view controller to add as a child.
            ///   - containerView: The `UIView` that will contain the child view controller's root view.
            func addChildViewController(_ child: UIViewController, toContainerView containerView: UIView) {
                child.cancelContainmentChange()
                if child.viewIfLoaded?.superview !== containerView {
                    child.restoreAutoresizing()
                }
                addChild(child)
                containerView.addSubview(child.view)
                child.didMove(toParent: self)
            }

            /// Helper method to remove a `UIViewController` and its view from its parent view controller hierarchy.
            ///
            /// The view controller receives `willMove(toParent:)` once before its view is removed,
            /// and `didMove(toParent:)` once, from `removeFromParent()`, after its view is removed.
            /// If a transition or fade was hiding the view, it gets back the opacity it had before.
            func removeViewAndControllerFromParentViewController() {
                guard parent != nil else {
                    return
                }

                if !hasAnnouncedDeparture {
                    willMove(toParent: nil)
                }
                view.removeFromSuperview()
                restoreAutoresizing()
                cancelContainmentChange()
                removeFromParent()
            }

            /// Transitions from an existing child view controller to a new child view controller with a fade animation.
            /// The new child fills the selected container, including when there is no previous child.
            ///
            /// Transitions and fades can overlap, and the child requested last stays. Going back to a child that is still
            /// leaving keeps it and removes the child that was replacing it. Starting another transition away from
            /// `newChild` before this one finishes is also supported: `newChild` then receives
            /// `willMove(toParent: nil)` and, once removed, `didMove(toParent: nil)`, without a `didMove(toParent:)` for
            /// the earlier transition. A previous child that moves to another parent in the meantime stays there.
            ///
            /// The previous child gets back the opacity it had before the transition once it's removed.
            /// - Parameters:
            ///   - fromChild: The previous child view controller to be removed. If `nil`, the new child will simply fade in.
            ///   - newChild: The new child view controller to add.
            ///   - containerView: An optional view to insert the child in. If `nil`, the parent view controller's root view is used. Defaults to `nil`.
            ///   - duration: The duration of the transition animation. Defaults to 0.5 seconds.
            ///   - delay: The delay before starting the animation. Defaults to 0.0 seconds.
            ///   - completion: An optional completion handler called on the main actor after the animation finishes
            ///     and the previous child has been removed. It's called exactly once, also when a later change takes
            ///     over, and before this method returns when both children are the same.
            /// - Returns: The `newChild` view controller.
            @discardableResult func transition(
                fromChild child: UIViewController?,
                toNewChild newChild: UIViewController,
                inContainerView containerView: UIView? = nil,
                duration: TimeInterval = 0.5,
                delay: TimeInterval = 0.0,
                completion: CompletionHandler? = nil
            ) -> UIViewController {

                // The same child has nothing to do, unless an earlier transition is still removing it.
                guard child !== newChild || newChild.isLeaving else {
                    completion?()
                    return newChild
                }

                // UIKit's containment order: the outgoing child is told first, the incoming child
                // receives `didMove(toParent:)` only after the transition finishes.
                // A child that a still-running transition is adding is superseded by this one: it is told it is
                // leaving and never receives `didMove(toParent:)` for the earlier transition.
                let departures = startDepartures(of: child, for: newChild)
                let arrival = ChildContainmentChange(kind: .arrival, parent: self)
                newChild.containmentChange = arrival

                newChild.view.alpha = 0
                addOrKeepChild(newChild)
                newChild.pinView(in: containerView ?? view)

                UIView.animateKeyframes(withDuration: duration, delay: delay, options: .beginFromCurrentState, animations: {
                    for departure in departures {
                        departure.child.view.alpha = 0.0
                    }
                    newChild.view.alpha = 1.0
                }, completion: { _ in
                    // UIKit calls animation completions on the main thread.
                    MainActor.assumeIsolated {
                        for departure in departures {
                            departure.child.finish(departure.change)
                        }
                        if newChild.containmentChange === arrival {
                            newChild.containmentChange = nil
                            if newChild.parent === self {
                                newChild.didMove(toParent: self)
                            }
                        }
                        completion?()
                    }
                })
                return newChild
            }

            /// Fades in the view controller's view while adding it to a parent view controller's hierarchy.
            /// The view fills the parent's view.
            ///
            /// Fading in a view controller that a fade or transition is still removing keeps it, and removes the child
            /// that was replacing it.
            /// - Parameters:
            ///   - parent: The parent view controller to add this view controller to.
            ///   - duration: The duration of the fade-in animation. Defaults to 0.5 seconds.
            ///   - delay: The delay before starting the animation. Defaults to 0.0 seconds.
            ///   - completion: An optional completion handler called on the main actor after the animation finishes.
            func fadeIn(
                in parent: UIViewController,
                duration: TimeInterval = 0.5,
                delay: TimeInterval = 0.0,
                completion: CompletionHandler? = nil
            ) {
                let departures = parent.startDepartures(of: nil, for: self)
                let arrival = ChildContainmentChange(kind: .arrival, parent: parent)
                containmentChange = arrival

                view.alpha = 0
                parent.addOrKeepChild(self)
                pinView(in: parent.view)
                didMove(toParent: parent)
                UIView.animateKeyframes(withDuration: duration, delay: delay, options: .beginFromCurrentState, animations: {
                    for departure in departures {
                        departure.child.view.alpha = 0.0
                    }
                    self.view.alpha = 1.0
                }, completion: { _ in
                    // UIKit calls animation completions on the main thread.
                    MainActor.assumeIsolated {
                        for departure in departures {
                            departure.child.finish(departure.change)
                        }
                        if self.containmentChange === arrival {
                            self.containmentChange = nil
                        }
                        completion?()
                    }
                })
            }

            /// Fades out the view controller's view before removing it from the hierarchy.
            ///
            /// The view gets back the opacity it had before the fade once it's removed. The view controller isn't
            /// removed when it's shown again, or moved to another parent, before the fade finishes.
            /// - Parameters:
            ///   - duration: The duration of the fade-out animation. Defaults to 0.5 seconds.
            ///   - delay: The delay before starting the animation. Defaults to 0.0 seconds.
            ///   - completion: An optional completion handler called on the main actor after the animation finishes
            ///     and the view controller has been removed. It's called exactly once, also when a later change takes over.
            func fadeOut(duration: TimeInterval = 0.5, delay: TimeInterval = 0.0, completion: CompletionHandler? = nil) {
                let departure = startDeparture(isAnnounced: hasAnnouncedDeparture)
                UIView.animateKeyframes(withDuration: duration, delay: delay, options: .beginFromCurrentState, animations: {
                    self.view.alpha = 0.0
                }, completion: { _ in
                    // UIKit calls animation completions on the main thread.
                    MainActor.assumeIsolated {
                        self.finish(departure)
                        completion?()
                    }
                })
            }
        }

        private let containmentChangeKey: StaticString = "calder.UIViewController.containmentChange"

        private let hasReplacedAutoresizingKey: StaticString = "calder.UIViewController.hasReplacedAutoresizing"

        private extension UIViewController {
            /// The transition or fade that decides whether this view controller stays, or `nil` when none is running.
            var containmentChange: ChildContainmentChange? {
                get {
                    objc_getAssociatedObject(self, containmentChangeKey.utf8Start) as? ChildContainmentChange
                }
                set {
                    objc_setAssociatedObject(self, containmentChangeKey.utf8Start, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                }
            }

            /// Whether `pinView(in:)` turned off the translation of the view's autoresizing mask.
            var hasReplacedAutoresizing: Bool {
                get {
                    objc_getAssociatedObject(self, hasReplacedAutoresizingKey.utf8Start) as? Bool ?? false
                }
                set {
                    objc_setAssociatedObject(self, hasReplacedAutoresizingKey.utf8Start, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                }
            }

            /// Whether a running transition or fade is removing this view controller.
            var isLeaving: Bool {
                guard case .departure = containmentChange?.kind else {
                    return false
                }
                return true
            }

            /// Whether a running transition has already told this view controller that it's leaving its current parent.
            var hasAnnouncedDeparture: Bool {
                guard let containmentChange, containmentChange.parent === parent else {
                    return false
                }
                return containmentChange.hasAnnouncedDeparture
            }

            /// Starts removing `child` and every child that `newChild` supersedes: those that running transitions are
            /// showing instead of `child` or `newChild`.
            func startDepartures(
                of child: UIViewController?,
                for newChild: UIViewController
            ) -> [(child: UIViewController, change: ChildContainmentChange)] {
                var outgoing: [UIViewController] = []
                for start in [child, newChild] {
                    var next = start
                    while let current = next {
                        next = current.isLeaving ? current.containmentChange?.replacement : nil
                        // A replacement that has moved to another parent stays there.
                        let isOutgoing = current === child || current.parent === self
                        if isOutgoing, current !== newChild, !outgoing.contains(current) {
                            outgoing.append(current)
                        }
                    }
                }
                return outgoing.map { child in
                    if child.parent != nil, !child.hasAnnouncedDeparture {
                        child.willMove(toParent: nil)
                    }
                    return (child, child.startDeparture(replacement: newChild, isAnnounced: child.parent != nil))
                }
            }

            /// Makes this view controller leave its parent, remembering the opacity it had before it started to fade.
            func startDeparture(replacement: UIViewController? = nil, isAnnounced: Bool) -> ChildContainmentChange {
                let alpha = if case let .departure(alpha) = containmentChange?.kind {
                    alpha
                } else {
                    view.alpha
                }
                let departure = ChildContainmentChange(
                    kind: .departure(alpha: alpha),
                    parent: parent,
                    replacement: replacement ?? containmentChange?.replacement,
                    hasAnnouncedDeparture: isAnnounced
                )
                containmentChange = departure
                return departure
            }

            /// Removes this view controller at the end of `departure`, unless a later change has taken over.
            func finish(_ departure: ChildContainmentChange) {
                guard containmentChange === departure else {
                    return
                }
                if parent != nil, parent === departure.parent {
                    removeViewAndControllerFromParentViewController()
                } else if parent != nil || view.superview == nil {
                    cancelContainmentChange()
                } else {
                    // The view was shown without containment, so it stays in the hierarchy and has to stay hidden.
                    containmentChange = nil
                }
            }

            /// Ends the running change, if any, and shows the view with the opacity it had before it started to fade out.
            func cancelContainmentChange() {
                let kind = containmentChange?.kind
                containmentChange = nil
                if case let .departure(alpha) = kind {
                    view.layer.removeAllAnimations()
                    view.alpha = alpha
                }
            }

            /// Adds `child`, or tells it that it stays when it's already a child of this view controller.
            /// `addChild(_:)` would first remove such a child, and send it the callbacks of that removal.
            func addOrKeepChild(_ child: UIViewController) {
                if child.parent === self {
                    child.willMove(toParent: self)
                } else {
                    addChild(child)
                }
            }

            /// Gives a view that `pinView(in:)` pinned its autoresizing back, because it loses its constraints when it
            /// leaves its container and would have no size without either.
            func restoreAutoresizing() {
                if hasReplacedAutoresizing {
                    view.translatesAutoresizingMaskIntoConstraints = true
                    hasReplacedAutoresizing = false
                }
            }

            /// Makes the view fill `container`, which it's added to.
            func pinView(in container: UIView) {
                // A view that is brought back before it was removed still has its constraints.
                let isPinned = view.superview === container && !view.translatesAutoresizingMaskIntoConstraints
                if view.translatesAutoresizingMaskIntoConstraints {
                    view.translatesAutoresizingMaskIntoConstraints = false
                    hasReplacedAutoresizing = true
                }
                container.addSubview(view)
                if !isPinned {
                    NSLayoutConstraint.activate {
                        view.pinned(to: container)
                    }
                }
            }
        }
    #endif

#endif
