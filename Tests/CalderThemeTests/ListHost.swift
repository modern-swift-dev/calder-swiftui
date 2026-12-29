#if os(macOS)
    import AppKit
    import SwiftUI

    /// Hosts a SwiftUI list in a window, so tests can scroll it and wait for it to update.
    @MainActor final class ListHost {
        private let window: NSWindow

        /// Hosts `view` in a new window. Call `close()` when the test ends.
        init(_ view: some View) {
            _ = NSApplication.shared
            window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 600), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: view)
            layout()
        }

        func close() {
            window.close()
        }

        /// Updates the list until `condition` holds.
        /// - Returns: `false` if the condition doesn't hold within about three seconds.
        func settles(until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< 300 {
                layout()
                if condition() {
                    return true
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }

        /// Updates the list long enough for its pending appearances and tasks to run.
        func settle() async {
            for _ in 0 ..< 30 {
                layout()
                try? await Task.sleep(for: .milliseconds(10))
            }
        }

        /// Scrolls the hosted list to one end.
        func scroll(to edge: VerticalEdge) {
            func scrollView(in view: NSView) -> NSScrollView? {
                (view as? NSScrollView) ?? view.subviews.lazy.compactMap(scrollView).first
            }
            guard let scrollView = window.contentView.flatMap(scrollView), let document = scrollView.documentView else {
                return
            }
            let bottom = max(0, document.frame.height - scrollView.contentView.bounds.height)
            scrollView.contentView.scroll(to: CGPoint(x: 0, y: edge == .bottom ? bottom : 0))
            scrollView.reflectScrolledClipView(scrollView.contentView)
            layout()
        }

        private func layout() {
            window.contentView?.layoutSubtreeIfNeeded()
        }
    }
#endif
