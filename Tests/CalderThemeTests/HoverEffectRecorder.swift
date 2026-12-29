#if os(visionOS)
    import SwiftUI
    import UIKit

    /// Hosts a view and finds the hover effects that its controls ask the system for.
    @MainActor enum HoverEffectRecorder {
        /// The sizes of the views that ask for the default hover effect.
        static func sizes(in view: some View) -> [CGSize] {
            let log = Log()
            host(view.defaultHoverEffect(RecordingEffect(log: log))) { _ in }
            return log.sizes
        }

        /// The size `view` takes when nothing constrains it.
        static func size(of view: some View) -> CGSize {
            UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 1000, height: 1000))
        }

        /// The layer that clips the first system highlight in `view`.
        static func highlight(in view: some View) -> CALayer? {
            host(view) { root in
                func glow(in view: UIView) -> UIView? {
                    String(describing: type(of: view)).contains("GlowEffectView") ? view : view.subviews.lazy.compactMap(glow).first
                }
                return glow(in: root)?.superview?.layer
            }
        }

        private static func host<Value>(_ view: some View, _ body: (UIView) -> Value) -> Value {
            let controller = UIHostingController(rootView: view)
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 500, height: 400))
            window.rootViewController = controller
            window.isHidden = false
            window.layoutIfNeeded()
            defer { window.isHidden = true }
            return body(controller.view)
        }

        private final class Log {
            var sizes: [CGSize] = []
        }

        private struct RecordingEffect: CustomHoverEffect {
            let log: Log

            func body(content: Content) -> some CustomHoverEffect {
                content.hoverEffect { effect, isActive, proxy in
                    // SwiftUI evaluates the effect for both states.
                    if !isActive {
                        log.sizes.append(proxy.size)
                    }
                    return effect.opacity(isActive ? 0.5 : 1)
                }
            }
        }
    }
#endif
