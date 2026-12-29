#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)
        import Combine
        import Foundation
        import UIKit

        public extension UIScrollView {
            /// Scrolls the scroll view to make a specific subview visible.
            ///
            /// If the subview has an `inputAccessoryView`, the space below the subview is shown too, as far as it
            /// fits, so the accessory doesn't cover the subview.
            /// - Parameter view: The subview to scroll to.
            func scrollToSubview(_ view: UIView) {
                var rect = view.convert(view.bounds, to: self)
                #if !os(visionOS)
                    if let accessoryView = view.inputAccessoryView {
                        let visibleHeight = bounds.inset(by: adjustedContentInset).height
                        rect.size.height = max(rect.height, min(rect.height + accessoryView.frame.height, visibleHeight))
                    }
                #endif
                scrollRectToVisible(rect, animated: true)
            }

            /// Sets up automatic adjustment of the scroll view's content inset to accommodate the keyboard.
            ///
            /// While the keyboard is shown, the bottom inset grows by the height it covers, wherever the window is on
            /// the screen. The part UIKit already adds for the safe area is left out, so it counts once. Hiding the
            /// keyboard, or ending the subscription, restores your insets.
            ///
            /// You can change `contentInset` while the adjustment is active. With the keyboard shown, `contentInset`
            /// includes its part, so add to or subtract from the bottom inset. A bottom inset smaller than that part is
            /// taken as a new value without the keyboard, which is added again at the next keyboard change.
            ///
            /// UIKit posts the keyboard notifications on the main thread, and the insets update as each one arrives,
            /// including while the scroll view is tracking a touch, such as during interactive keyboard dismissal.
            /// - Parameter keepCentered: A boolean indicating whether the content should be centered vertically between
            ///   the safe area and the keyboard. The centered position replaces the top inset while the keyboard is
            ///   shown.
            /// - Returns: An `AnyCancellable` that ends the adjustment and restores your insets when it's canceled or
            ///   released, or `nil` on tvOS.
            func setupKeyboardAutoAdjustment(keepCentered: Bool) -> AnyCancellable? {
                #if os(tvOS)
                    return nil
                #else
                    let adjustment = KeyboardInsetAdjustment(scrollView: self, keepCentered: keepCentered)
                    let subscription = NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification, object: nil)
                        .sink { notification in
                            if let keyboard = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue {
                                adjustment.update(keyboardFrame: keyboard.cgRectValue)
                            }
                        }
                    return AnyCancellable {
                        subscription.cancel()
                        // The last reference can be released on any thread.
                        if Thread.isMainThread {
                            MainActor.assumeIsolated { adjustment.restore() }
                        } else {
                            Task { @MainActor in adjustment.restore() }
                        }
                    }
                #endif
            }

            /// Adjusts the scroll view's top content inset to center its content vertically.
            ///
            /// The content is centered in the safe area, unless `contentInsetAdjustmentBehavior` is `.never`.
            /// - Parameter bottomDelta: The height covered at the bottom of the scroll view, for example by the keyboard,
            ///   including the part of the safe area it covers.
            func adjustInset(toCenterVertically bottomDelta: CGFloat) {
                contentInset.top = topInset(toCenterVertically: bottomDelta)
            }
        }

        extension UIScrollView {
            /// The top content inset that centers the content between the top of the safe area and the area covered at
            /// the bottom.
            func topInset(toCenterVertically bottomDelta: CGFloat) -> CGFloat {
                layoutIfNeeded()
                let safeArea = contentInsetAdjustmentBehavior == .never ? .zero : safeAreaInsets
                let space = bounds.height - safeArea.top - max(safeArea.bottom, bottomDelta) - contentSize.height
                let automaticTop = adjustedContentInset.top - contentInset.top
                return max(safeArea.top + max(space, 0) * 0.5 - automaticTop, 0)
            }
        }
    #endif

#endif
