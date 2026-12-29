#if canImport(UIKit) && canImport(WebKit) && !os(watchOS)
    import CalderUIKit
    import UIKit
    import WebKit

    /// A self-sizing web view in a scroll view and a window, with only its width fixed.
    @MainActor final class HostedWebView {
        let webView: SelfSizingWebView
        private let window = UIWindow(frame: CGRect(x: 0, y: 200, width: 800, height: 400))
        private let widthConstraint: NSLayoutConstraint

        var width: CGFloat {
            get { widthConstraint.constant }
            set { widthConstraint.constant = newValue }
        }

        init(configuration: WKWebViewConfiguration = WKWebViewConfiguration()) {
            webView = SelfSizingWebView(frame: CGRect(x: 0, y: 0, width: 400, height: 150), configuration: configuration)
            let scrollView = UIScrollView(frame: window.bounds)
            scrollView.contentInsetAdjustmentBehavior = .never
            webView.scrollView.contentInsetAdjustmentBehavior = .never
            webView.translatesAutoresizingMaskIntoConstraints = false
            scrollView.addSubview(webView)
            window.addSubview(scrollView)
            widthConstraint = webView.widthAnchor.constraint(equalToConstant: 400)
            NSLayoutConstraint.activate([
                widthConstraint,
                webView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
                webView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
                webView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor)
            ])
            window.isHidden = false
        }

        /// Waits until the view has the height, at a zoom scale.
        ///
        /// WebKit resets a zoom scale set just after a page loads, so this sets it until it stays.
        /// - Returns: `false` if it doesn't within the time WebKit's slow first start on a new simulator can take.
        func reaches(height: CGFloat, zoomScale: CGFloat = 1) async throws -> Bool {
            let deadline = ContinuousClock.now + .seconds(30)
            while abs(webView.frame.height - height) > 0.5 || webView.scrollView.zoomScale != zoomScale {
                guard ContinuousClock.now < deadline else {
                    return false
                }
                if !webView.isLoading, webView.scrollView.zoomScale != zoomScale {
                    webView.scrollView.setZoomScale(zoomScale, animated: false)
                }
                try await Task.sleep(for: .milliseconds(20))
            }
            return true
        }

        /// Waits until a loaded page has kept the view at one height for several of its half-second updates.
        /// - Returns: The height, or `nil` if it keeps changing.
        func settledHeight() async throws -> CGFloat? {
            let deadline = ContinuousClock.now + .seconds(30)
            var height = webView.frame.height
            var since = ContinuousClock.now
            while webView.isLoading || ContinuousClock.now - since < .seconds(2) {
                guard ContinuousClock.now < deadline else {
                    return nil
                }
                try await Task.sleep(for: .milliseconds(20))
                if webView.isLoading || webView.frame.height != height {
                    height = webView.frame.height
                    since = .now
                }
            }
            return height
        }
    }
#endif
