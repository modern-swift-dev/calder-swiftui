#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS) && !os(tvOS)
        import UIKit

        /// Adds the space the keyboard covers to the insets of a scroll view, and gives the caller's insets back.
        @MainActor final class KeyboardInsetAdjustment {

            /// An inset as the caller set it, and as this adjustment replaced it.
            private struct Inset {
                let caller: CGFloat
                let adjusted: CGFloat
            }

            private weak var scrollView: UIScrollView?
            private let keepCentered: Bool
            private var bottom: Inset?
            private var top: Inset?

            init(scrollView: UIScrollView, keepCentered: Bool) {
                self.scrollView = scrollView
                self.keepCentered = keepCentered
            }

            /// Makes room for a keyboard, or restores the caller's insets when it covers nothing.
            /// - Parameter keyboardFrame: The keyboard's frame in screen coordinates.
            func update(keyboardFrame: CGRect) {
                guard let scrollView else {
                    return
                }
                let covered = scrollView.bounds.intersection(scrollView.convert(keyboardFrame: keyboardFrame)).height
                guard covered > 0 else {
                    restore()
                    return
                }
                let caller = callerInsets(of: scrollView)
                // The new insets can make short content scrollable. UIKit then adds the safe area to them, so they
                // have to be calculated again.
                for _ in 0 ..< 2 {
                    var insets = caller
                    let automaticBottom = scrollView.adjustedContentInset.bottom - scrollView.contentInset.bottom
                    insets.bottom += max(covered - automaticBottom, 0)
                    if keepCentered {
                        insets.top = scrollView.topInset(toCenterVertically: covered)
                        top = Inset(caller: caller.top, adjusted: insets.top)
                    }
                    bottom = Inset(caller: caller.bottom, adjusted: insets.bottom)
                    scrollView.contentInset = insets
                }
            }

            /// Restores the caller's insets.
            func restore() {
                if let scrollView {
                    scrollView.contentInset = callerInsets(of: scrollView)
                }
                bottom = nil
                top = nil
            }

            /// The insets without the keyboard, including changes the caller made to the adjusted ones.
            private func callerInsets(of scrollView: UIScrollView) -> UIEdgeInsets {
                var insets = scrollView.contentInset
                if let bottom {
                    let keyboardPart = bottom.adjusted - bottom.caller
                    if insets.bottom == bottom.adjusted {
                        insets.bottom = bottom.caller
                    } else if insets.bottom >= keyboardPart {
                        insets.bottom -= keyboardPart
                    }
                    // A smaller value can't include the keyboard's part, so the caller has assigned their own.
                }
                if let top, insets.top == top.adjusted {
                    insets.top = top.caller
                }
                return insets
            }
        }

        private extension UIScrollView {
            func convert(keyboardFrame: CGRect) -> CGRect {
                #if !os(visionOS)
                    if let window {
                        return convert(keyboardFrame, from: window.screen.coordinateSpace)
                    }
                #endif
                return convert(keyboardFrame, from: nil)
            }
        }
    #endif

#endif
