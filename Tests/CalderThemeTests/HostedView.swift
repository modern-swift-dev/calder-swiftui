#if os(iOS)
    import Accessibility
    import SwiftUI
    import UIKit

    /// Keeps a SwiftUI view in a window, so that a test can change it and read what it shows and exposes afterwards.
    @MainActor final class HostedView<Content: View> {
        private let controller: UIHostingController<Content>
        private let window: UIWindow

        /// Hosts `content` in a key window of the given size.
        init(_ content: Content, size: CGSize = CGSize(width: 390, height: 400)) {
            AccessibilityTree.enableAccessibility()
            controller = UIHostingController(rootView: content)
            window = UIWindow(frame: CGRect(origin: .zero, size: size))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            controller.view.layoutIfNeeded()
        }

        /// Replaces the content, keeping the identity of the views it has in common with the previous one.
        func update(_ content: Content) {
            controller.rootView = content
            controller.view.setNeedsLayout()
            controller.view.layoutIfNeeded()
        }

        /// The accessibility elements VoiceOver would see, in traversal order.
        var elements: [AccessibilityTree.Element] {
            AccessibilityTree.elements(in: controller.view)
        }

        /// The Audio Graph descriptor of the first chart, or `nil` when no element has one.
        var chartDescriptor: AXChartDescriptor? {
            AccessibilityTree.chartDescriptor(in: controller.view)
        }

        /// The scroll views in the content, outermost first.
        var scrollViews: [UIScrollView] {
            func scrollViews(in view: UIView) -> [UIScrollView] {
                ([view as? UIScrollView].compactMap(\.self)) + view.subviews.flatMap(scrollViews)
            }
            return scrollViews(in: controller.view)
        }

        /// Waits until `condition` is met, for at most three seconds.
        /// - Returns: Whether the condition was met.
        func settles(until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< 300 {
                controller.view.layoutIfNeeded()
                if condition() {
                    return true
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }

        /// Removes the window from the screen.
        func close() {
            window.isHidden = true
        }
    }
#endif
