#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    // Expected percentages follow the iOS body text style sizes, so run only on iOS.
    #if os(iOS) && !targetEnvironment(macCatalyst)
        @testable import CalderUIKit
        import Foundation
        import Testing
        import UIKit
        import WebKit

        @MainActor struct UIContentSizeCategoryExtTests {
            private final class NavigationDelegate: NSObject, WKNavigationDelegate {
                var onFinish: (() -> Void)?

                func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
                    onFinish?()
                    onFinish = nil
                }
            }

            // MARK: - webTextSizeAdjustment Tests

            /// Expected values follow Apple's body text style sizes (17 pt at `.large`).
            @Test(arguments: [
                (UIContentSizeCategory.unspecified, "auto"),
                (.extraSmall, "82%"),
                (.small, "88%"),
                (.medium, "94%"),
                (.large, "100%"),
                (.extraLarge, "112%"),
                (.extraExtraLarge, "124%"),
                (.extraExtraExtraLarge, "135%"),
                (.accessibilityMedium, "165%"),
                (.accessibilityLarge, "194%"),
                (.accessibilityExtraLarge, "235%"),
                (.accessibilityExtraExtraLarge, "276%"),
                (.accessibilityExtraExtraExtraLarge, "312%")
            ])
            func `web text size adjustment scales with the content size category`(
                category: UIContentSizeCategory,
                expected: String
            ) {
                #expect(category.webTextSizeAdjustment == expected)
            }

            // MARK: - adjust(webView:) Tests

            @Test func `adjust applies the text size adjustment to the page body`() async throws {
                let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
                let navigationDelegate = NavigationDelegate()
                webView.navigationDelegate = navigationDelegate
                await withCheckedContinuation { continuation in
                    navigationDelegate.onFinish = { continuation.resume() }
                    webView.loadHTMLString("<html><body>Text</body></html>", baseURL: nil)
                }

                UIContentSizeCategory.extraExtraLarge.adjust(webView: webView)

                let value = try await webView.evaluateJavaScript("document.body.style.webkitTextSizeAdjust")
                #expect(value as? String == "124%")
            }

            /// Pages load in desktop content mode by default on iPad, so run this on both an iPhone and an iPad.
            @Test(.timeLimit(.minutes(1)), arguments: [WKWebpagePreferences.ContentMode.recommended, .mobile])
            func `adjust renders larger text without adding up`(contentMode: WKWebpagePreferences.ContentMode) async throws {
                let configuration = WKWebViewConfiguration()
                configuration.defaultWebpagePreferences.preferredContentMode = contentMode
                let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 700, height: 200), configuration: configuration)
                let navigationDelegate = NavigationDelegate()
                webView.navigationDelegate = navigationDelegate
                await withCheckedContinuation { continuation in
                    navigationDelegate.onFinish = { continuation.resume() }
                    webView.loadHTMLString(
                        """
                        <html><head><meta name='viewport' content='width=device-width, initial-scale=1'></head>
                        <body style='margin:0;background:white;color:black'><span style='font-size:16px'>MMMMMM</span></body></html>
                        """,
                        baseURL: nil
                    )
                }
                let original = try await renderedTextWidth(in: webView)
                #expect(original > 40)

                UIContentSizeCategory.accessibilityLarge.adjust(webView: webView)
                let larger = try await renderedTextWidth(in: webView)
                #expect(abs(larger / original - 1.94) < 0.06)

                UIContentSizeCategory.accessibilityLarge.adjust(webView: webView)
                #expect(try await renderedTextWidth(in: webView) == larger)

                UIContentSizeCategory.large.adjust(webView: webView)
                #expect(try await renderedTextWidth(in: webView) == original)

                UIContentSizeCategory.accessibilityLarge.adjust(webView: webView)
                UIContentSizeCategory.unspecified.adjust(webView: webView)
                #expect(try await renderedTextWidth(in: webView) == original)
            }

            /// The width of the dark pixels in the web view, in points.
            private func renderedTextWidth(in webView: WKWebView) async throws -> CGFloat {
                let image = try await webView.takeSnapshot(configuration: nil)
                let cgImage = try #require(image.cgImage)
                let bitmap = try #require(RGBABitmap(image: cgImage))
                let darkColumns = (0 ..< bitmap.width).filter { x in
                    (0 ..< bitmap.height).contains { y in bitmap.pixel(x: x, y: y).red < 128 }
                }
                let first = try #require(darkColumns.first)
                let last = try #require(darkColumns.last)
                return CGFloat(last - first + 1) * image.size.width / CGFloat(bitmap.width)
            }
        }
    #endif

#endif
