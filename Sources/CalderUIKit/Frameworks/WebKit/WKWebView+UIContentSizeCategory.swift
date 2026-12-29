#if canImport(Darwin)
    #if canImport(UIKit) && canImport(WebKit)
        import CalderStdLib
        import Foundation
        import UIKit
        import WebKit

        public extension UIContentSizeCategory {

            /// The CSS `-webkit-text-size-adjust` value for this category, such as `"112%"`.
            ///
            /// The percentage is the body text style's scaled size relative to its size at
            /// `large`. The value is `"auto"` for `unspecified`.
            internal var webTextSizeAdjustment: String {
                guard self != .unspecified else {
                    return "auto"
                }
                let baseSize = Self.large.bodyPointSize
                let ratio = (bodyPointSize / baseSize).double

                let numberFormat = NumberFormatter()
                numberFormat.locale = .posix
                numberFormat.numberStyle = .percent
                return numberFormat.string(for: ratio.asNumber) ?? "auto"
            }

            private var bodyPointSize: CGFloat {
                let traits = UITraitCollection(preferredContentSizeCategory: self)
                return UIFont.preferredFont(forTextStyle: .body, compatibleWith: traits).pointSize
            }

            /// Applies this content size category to the text of a web view's page.
            ///
            /// Scales the text by the body text style's size for this category relative to `large`, or restores
            /// the page's own size for `unspecified`. Call it after the page finishes loading and again when the
            /// category changes; the scales don't add up.
            ///
            /// The page body's `-webkit-text-size-adjust` style scales only the text. WebKit ignores that style in
            /// desktop content mode, the default on iPad. There, the body's `zoom` style scales the whole page,
            /// including its images.
            /// - Parameter webView: The web view whose loaded page should be adjusted.
            @MainActor func adjust(webView: WKWebView) {
                // Two values that give the same font size mean that the page ignores `-webkit-text-size-adjust`.
                let javascript = """
                (function() {
                    const body = document.body;
                    const fontSizeAdjusted = function(value) {
                        body.style.webkitTextSizeAdjust = value;
                        return getComputedStyle(body).fontSize;
                    };
                    const adjustsText = fontSizeAdjusted('100%') !== fontSizeAdjusted('200%');
                    const scale = '\(webTextSizeAdjustment)';
                    const zooms = !adjustsText && scale !== 'auto' && scale !== '100%';
                    // In desktop content mode, WebKit sizes the text itself and undoes the zoom, except with `none`.
                    body.style.webkitTextSizeAdjust = zooms ? 'none' : scale;
                    body.style.zoom = zooms ? scale : '';
                })()
                """
                webView.evaluateJavaScript(javascript, completionHandler: nil)
            }
        }
    #endif

#endif
