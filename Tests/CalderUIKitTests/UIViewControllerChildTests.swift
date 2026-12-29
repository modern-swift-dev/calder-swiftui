#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if !os(macOS) && !os(watchOS)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit

        @MainActor struct UIViewControllerChildTests {
            /// Records containment callbacks and whether its view was in a hierarchy at each callback.
            private final class ContainmentRecorder: UIViewController {
                enum Event: Equatable {
                    case willMove(toParent: Bool)
                    case didMove(toParent: Bool, viewAttached: Bool)
                }

                var events: [Event] = []

                override func willMove(toParent parent: UIViewController?) {
                    super.willMove(toParent: parent)
                    events.append(.willMove(toParent: parent != nil))
                }

                override func didMove(toParent parent: UIViewController?) {
                    super.didMove(toParent: parent)
                    events.append(.didMove(toParent: parent != nil, viewAttached: viewIfLoaded?.superview != nil))
                }
            }

            // MARK: - addChildViewController Tests

            @Test func `add child view controller adds to parent`() {
                let parent = UIViewController()
                let child = UIViewController()
                let containerView = UIView()
                parent.view.addSubview(containerView)

                parent.addChildViewController(child, toContainerView: containerView)

                #expect(child.parent === parent)
                #expect(parent.children.contains(child))
            }

            @Test func `add child view controller adds view to container`() {
                let parent = UIViewController()
                let child = UIViewController()
                let containerView = UIView()
                parent.view.addSubview(containerView)

                parent.addChildViewController(child, toContainerView: containerView)

                #expect(child.view.superview === containerView)
            }

            @Test func `add child view controller multiple children`() {
                let parent = UIViewController()
                let child1 = UIViewController()
                let child2 = UIViewController()
                let containerView = UIView()
                parent.view.addSubview(containerView)

                parent.addChildViewController(child1, toContainerView: containerView)
                parent.addChildViewController(child2, toContainerView: containerView)

                #expect(parent.children.count == 2)
                #expect(parent.children.contains(child1))
                #expect(parent.children.contains(child2))
            }

            // MARK: - removeViewAndControllerFromParentViewController Tests

            @Test func `remove view and controller removes from parent`() {
                let parent = UIViewController()
                let child = UIViewController()
                let containerView = UIView()
                parent.view.addSubview(containerView)
                parent.addChildViewController(child, toContainerView: containerView)

                child.removeViewAndControllerFromParentViewController()

                #expect(child.parent == nil)
                #expect(!parent.children.contains(child))
            }

            @Test func `remove view and controller removes view`() {
                let parent = UIViewController()
                let child = UIViewController()
                let containerView = UIView()
                parent.view.addSubview(containerView)
                parent.addChildViewController(child, toContainerView: containerView)

                child.removeViewAndControllerFromParentViewController()

                #expect(child.view.superview == nil)
            }

            @Test func `remove view and controller no parent does nothing`() {
                let orphanChild = UIViewController()

                // Should not crash when called on VC without parent
                orphanChild.removeViewAndControllerFromParentViewController()

                #expect(orphanChild.parent == nil)
            }

            // MARK: - transition Tests

            @Test func `transition returns new child`() {
                let parent = UIViewController()
                _ = parent.view // Load view

                let newChild = UIViewController()
                let result = parent.transition(fromChild: nil, toNewChild: newChild)

                #expect(result === newChild)
            }

            @Test func `initial transition fills the supplied container`() {
                let parent = UIViewController()
                parent.view.frame = CGRect(x: 0, y: 0, width: 400, height: 600)
                let container = UIView(frame: CGRect(x: 20, y: 30, width: 150, height: 200))
                parent.view.addSubview(container)
                let child = UIViewController()

                parent.transition(fromChild: nil, toNewChild: child, inContainerView: container, duration: 0)
                container.layoutIfNeeded()

                #expect(child.parent === parent)
                #expect(child.view.superview === container)
                #expect(child.view.frame == container.bounds)
            }

            @Test func `transition completion runs after the old child is removed`() async {
                let parent = UIViewController()
                let oldChild = UIViewController()
                parent.addChildViewController(oldChild, toContainerView: parent.view)

                let oldChildWasAttached = await withCheckedContinuation { continuation in
                    parent.transition(fromChild: oldChild, toNewChild: UIViewController(), duration: 0) {
                        continuation.resume(returning: oldChild.parent != nil || oldChild.view.superview != nil)
                    }
                }

                #expect(!oldChildWasAttached)
            }

            // MARK: - Containment Callback Tests

            @Test func `add child view controller sends containment callbacks once in order`() {
                let parent = UIViewController()
                let child = ContainmentRecorder()

                parent.addChildViewController(child, toContainerView: parent.view)

                #expect(child.events == [.willMove(toParent: true), .didMove(toParent: true, viewAttached: true)])
            }

            @Test func `remove view and controller sends containment callbacks once in order`() {
                let parent = UIViewController()
                let child = ContainmentRecorder()
                parent.addChildViewController(child, toContainerView: parent.view)
                child.events.removeAll()

                child.removeViewAndControllerFromParentViewController()

                #expect(child.events == [.willMove(toParent: false), .didMove(toParent: false, viewAttached: false)])
            }

            @Test func `transition sends containment callbacks once in UIKit's order`() async {
                let parent = UIViewController()
                let oldChild = ContainmentRecorder()
                let newChild = ContainmentRecorder()
                parent.addChildViewController(oldChild, toContainerView: parent.view)
                oldChild.events.removeAll()

                await withCheckedContinuation { continuation in
                    parent.transition(fromChild: oldChild, toNewChild: newChild, duration: 0) {
                        continuation.resume()
                    }
                    // Before the animation finishes, only the will-move callbacks have fired.
                    #expect(oldChild.events == [.willMove(toParent: false)])
                    #expect(newChild.events == [.willMove(toParent: true)])
                }

                #expect(oldChild.events == [.willMove(toParent: false), .didMove(toParent: false, viewAttached: false)])
                #expect(newChild.events == [.willMove(toParent: true), .didMove(toParent: true, viewAttached: true)])
            }

            @Test func `overlapping transitions keep containment callbacks consistent`() async {
                let parent = UIViewController()
                let first = ContainmentRecorder()
                let second = ContainmentRecorder()
                let third = ContainmentRecorder()
                parent.addChildViewController(first, toContainerView: parent.view)
                first.events.removeAll()

                await withCheckedContinuation { continuation in
                    var finished = 0
                    let completion: UIViewController.CompletionHandler = {
                        finished += 1
                        if finished == 2 {
                            continuation.resume()
                        }
                    }
                    // The second transition starts before the first one finishes.
                    parent.transition(fromChild: first, toNewChild: second, duration: 0, completion: completion)
                    parent.transition(fromChild: second, toNewChild: third, duration: 0, completion: completion)
                }

                #expect(first.events == [.willMove(toParent: false), .didMove(toParent: false, viewAttached: false)])
                // The superseded child is told it is leaving and never that it arrived.
                #expect(second.events == [.willMove(toParent: true), .willMove(toParent: false), .didMove(toParent: false, viewAttached: false)])
                #expect(third.events == [.willMove(toParent: true), .didMove(toParent: true, viewAttached: true)])
                #expect(parent.children == [third])
            }

            // MARK: - Overlapping Change Tests

            /// Shows an empty parent view controller in a window, because views outside a window don't animate.
            private func makeParentInWindow() -> (parent: UIViewController, window: UIWindow) {
                let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
                let parent = UIViewController()
                window.rootViewController = parent
                window.isHidden = false
                window.layoutIfNeeded()
                return (parent, window)
            }

            /// Starts animated changes back to back and waits until each of them has called its completion.
            /// - Returns: The number of completion calls of each change.
            private func completions(
                of changes: [(@escaping UIViewController.CompletionHandler) -> Void]
            ) async -> [Int] {
                var counts = changes.map { _ in 0 }
                await withCheckedContinuation { continuation in
                    for (index, change) in changes.enumerated() {
                        change {
                            counts[index] += 1
                            if counts.reduce(0, +) == counts.count {
                                continuation.resume()
                            }
                        }
                    }
                }
                return counts
            }

            /// Checks that `child` is the only child of `parent`, and that it's visible.
            private func expectOnlyChild(_ child: UIViewController, of parent: UIViewController, sourceLocation: SourceLocation = #_sourceLocation) {
                #expect(parent.children == [child], sourceLocation: sourceLocation)
                #expect(parent.view.subviews == [child.view], sourceLocation: sourceLocation)
                #expect(child.view.alpha == 1, sourceLocation: sourceLocation)
            }

            @Test func `reversing a transition keeps the child that was brought back`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let first = ContainmentRecorder()
                let second = ContainmentRecorder()
                parent.addChildViewController(first, toContainerView: parent.view)
                first.events.removeAll()

                let counts = await completions(of: [
                    { parent.transition(fromChild: first, toNewChild: second, duration: 0.05, completion: $0) },
                    { parent.transition(fromChild: second, toNewChild: first, duration: 0.05, completion: $0) }
                ])

                #expect(counts == [1, 1])
                expectOnlyChild(first, of: parent)
                #expect(first.events == [.willMove(toParent: false), .willMove(toParent: true), .didMove(toParent: true, viewAttached: true)])
                #expect(second.events == [.willMove(toParent: true), .willMove(toParent: false), .didMove(toParent: false, viewAttached: false)])
            }

            @Test func `reversing a transition twice keeps the last requested child`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let first = UIViewController()
                let second = UIViewController()
                parent.addChildViewController(first, toContainerView: parent.view)

                let counts = await completions(of: [
                    { parent.transition(fromChild: first, toNewChild: second, duration: 0.05, completion: $0) },
                    { parent.transition(fromChild: second, toNewChild: first, duration: 0.05, completion: $0) },
                    { parent.transition(fromChild: first, toNewChild: second, duration: 0.05, completion: $0) }
                ])

                #expect(counts == [1, 1, 1])
                expectOnlyChild(second, of: parent)
                #expect(second.view.frame == parent.view.bounds)
            }

            @Test func `a transition away from a child that is still leaving replaces the earlier new child`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let first = UIViewController()
                let second = UIViewController()
                let third = UIViewController()
                parent.addChildViewController(first, toContainerView: parent.view)

                _ = await completions(of: [
                    { parent.transition(fromChild: first, toNewChild: second, duration: 0.05, completion: $0) },
                    { parent.transition(fromChild: first, toNewChild: third, duration: 0.05, completion: $0) }
                ])

                expectOnlyChild(third, of: parent)
            }

            @Test func `fading in a child that a transition is replacing brings it back`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let first = UIViewController()
                let second = UIViewController()
                parent.addChildViewController(first, toContainerView: parent.view)

                _ = await completions(of: [
                    { parent.transition(fromChild: first, toNewChild: second, duration: 0.05, completion: $0) },
                    { first.fadeIn(in: parent, duration: 0.05, completion: $0) }
                ])

                expectOnlyChild(first, of: parent)
            }

            @Test func `fading in during a fade out keeps the view controller`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let child = UIViewController()
                parent.addChildViewController(child, toContainerView: parent.view)

                let counts = await completions(of: [
                    { child.fadeOut(duration: 0.05, completion: $0) },
                    { child.fadeIn(in: parent, duration: 0.05, completion: $0) }
                ])

                #expect(counts == [1, 1])
                expectOnlyChild(child, of: parent)
            }

            @Test func `adding a child during its fade out keeps it visible`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let child = UIViewController()
                parent.addChildViewController(child, toContainerView: parent.view)

                _ = await completions(of: [
                    { completion in
                        child.fadeOut(duration: 0.05, completion: completion)
                        parent.addChildViewController(child, toContainerView: parent.view)
                    }
                ])

                expectOnlyChild(child, of: parent)
            }

            @Test(arguments: [true, false])
            func `a child moved to another parent during a transition stays there`(usesHelper: Bool) async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let other = UIViewController()
                parent.addChildViewController(other, toContainerView: parent.view)
                let moved = UIViewController()
                let replacement = UIViewController()
                parent.addChildViewController(moved, toContainerView: parent.view)

                _ = await completions(of: [
                    { completion in
                        parent.transition(fromChild: moved, toNewChild: replacement, duration: 0.05, completion: completion)
                        if usesHelper {
                            other.addChildViewController(moved, toContainerView: other.view)
                        } else {
                            moved.view.removeFromSuperview()
                            moved.removeFromParent()
                            other.addChild(moved)
                            other.view.addSubview(moved.view)
                            moved.didMove(toParent: other)
                        }
                    }
                ])

                expectOnlyChild(moved, of: other)
                #expect(parent.children == [other, replacement])
            }

            @Test func `a new child moved to another parent during a transition stays there with its size`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let other = UIViewController()
                parent.addChildViewController(other, toContainerView: parent.view)
                let moved = UIViewController()

                _ = await completions(of: [
                    { completion in
                        parent.transition(fromChild: nil, toNewChild: moved, duration: 0.05, completion: completion)
                        window.layoutIfNeeded()
                        other.addChildViewController(moved, toContainerView: other.view)
                    }
                ])
                window.layoutIfNeeded()

                expectOnlyChild(moved, of: other)
                #expect(moved.view.frame == CGRect(x: 0, y: 0, width: 320, height: 480))
                #expect(parent.children == [other])
            }

            @Test func `bringing a child back leaves its replacement in the parent it moved to`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let other = UIViewController()
                parent.addChildViewController(other, toContainerView: parent.view)
                let first = UIViewController()
                let moved = UIViewController()
                parent.addChildViewController(first, toContainerView: parent.view)

                _ = await completions(of: [
                    { completion in
                        parent.transition(fromChild: first, toNewChild: moved, duration: 0.05, completion: completion)
                        other.addChildViewController(moved, toContainerView: other.view)
                    },
                    { first.fadeIn(in: parent, duration: 0.05, completion: $0) }
                ])

                expectOnlyChild(moved, of: other)
                #expect(parent.children == [other, first])
                #expect(first.view.alpha == 1)
            }

            @Test func `transition to the same child calls its completion once`() {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let child = UIViewController()
                parent.addChildViewController(child, toContainerView: parent.view)

                var completionCount = 0
                parent.transition(fromChild: child, toNewChild: child) {
                    completionCount += 1
                }

                #expect(completionCount == 1)
                expectOnlyChild(child, of: parent)
            }

            @Test(arguments: [1, 0.5])
            func `a removed child gets its opacity back`(alpha: CGFloat) async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let transitioned = UIViewController()
                let faded = UIViewController()
                for child in [transitioned, faded] {
                    child.view.alpha = alpha
                    parent.addChildViewController(child, toContainerView: parent.view)
                }

                _ = await completions(of: [
                    { parent.transition(fromChild: transitioned, toNewChild: UIViewController(), duration: 0.05, completion: $0) },
                    { faded.fadeOut(duration: 0.05, completion: $0) }
                ])

                for child in [transitioned, faded] {
                    #expect(child.parent == nil)
                    #expect(child.view.alpha == alpha)
                }
            }

            @Test func `a child that was faded in and out shows again when added back`() async {
                let (parent, window) = makeParentInWindow()
                defer { window.isHidden = true }
                let child = UIViewController()
                _ = await completions(of: [{ child.fadeIn(in: parent, duration: 0, completion: $0) }])
                _ = await completions(of: [{ child.fadeOut(duration: 0, completion: $0) }])

                parent.addChildViewController(child, toContainerView: parent.view)
                window.layoutIfNeeded()

                expectOnlyChild(child, of: parent)
                #expect(child.view.frame == parent.view.bounds)
            }

            @Test func `fade in pins the child to its parent`() {
                let parent = UIViewController()
                parent.view.frame = CGRect(x: 0, y: 0, width: 150, height: 200)
                let child = UIViewController()

                child.fadeIn(in: parent, duration: 0)
                parent.view.layoutIfNeeded()
                #expect(child.view.frame == CGRect(x: 0, y: 0, width: 150, height: 200))

                parent.view.frame.size = CGSize(width: 300, height: 100)
                parent.view.layoutIfNeeded()
                #expect(child.view.frame == CGRect(x: 0, y: 0, width: 300, height: 100))
            }

            // MARK: - fadeOut Tests

            @Test func `fade out completion runs after the view controller is removed`() async {
                let parent = UIViewController()
                let child = UIViewController()
                parent.addChildViewController(child, toContainerView: parent.view)

                let childWasAttached = await withCheckedContinuation { continuation in
                    child.fadeOut(duration: 0) {
                        continuation.resume(returning: child.parent != nil || child.view.superview != nil)
                    }
                }

                #expect(!childWasAttached)
            }

            @Test func `transition same child returns same`() {
                let parent = UIViewController()
                _ = parent.view // Load view

                let child = UIViewController()
                parent.addChildViewController(child, toContainerView: parent.view)

                let result = parent.transition(fromChild: child, toNewChild: child)

                #expect(result === child)
            }
        }
    #endif

#endif
