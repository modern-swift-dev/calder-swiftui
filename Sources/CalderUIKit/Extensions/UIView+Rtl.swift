#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)
        import UIKit

        public extension UIView {

            /// Whether UIKit lays out the view's own content from right to left.
            ///
            /// This is the view's `effectiveUserInterfaceLayoutDirection`, so it takes the view's
            /// `semanticContentAttribute` and its traits into account. For example, it's `false` for a view with the
            /// `.playback` attribute in a right-to-left app.
            var isLayoutRtL: Bool {
                effectiveUserInterfaceLayoutDirection == .rightToLeft
            }
        }
    #endif

#endif
