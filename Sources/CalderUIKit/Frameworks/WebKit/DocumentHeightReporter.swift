#if canImport(UIKit) && canImport(WebKit)

    import Foundation
    import WebKit

    /// Passes the height of the document in a ``SelfSizingWebView`` from the page to the view.
    ///
    /// The scroll view's content size can't tell: it is never smaller than the view itself.
    @MainActor final class DocumentHeightReporter: NSObject, WKScriptMessageHandler {

        private static let name = "calderDocumentHeight"

        /// Keeps the script and the handler out of the page's reach, and out of the way of the app's own.
        private static let contentWorld = WKContentWorld.world(name: "CalderSelfSizingWebView")

        /// Makes the pages loaded with `userContentController` report their height.
        ///
        /// Web views can share a controller, which accepts a handler name only once.
        static func install(in userContentController: WKUserContentController) {
            guard !userContentController.userScripts.contains(where: { $0.source == source }) else {
                return
            }
            userContentController.removeScriptMessageHandler(forName: name, contentWorld: contentWorld)
            userContentController.add(Self(), contentWorld: contentWorld, name: name)
            userContentController.addUserScript(
                WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: contentWorld)
            )
        }

        /// Asks the page to measure its document again, for changes that it can't observe itself.
        ///
        /// Clears the view's document height if the page doesn't have the script, so it's not the previous page's.
        static func measure(in webView: SelfSizingWebView) {
            let script = "globalThis.calderMeasure ? (calderMeasure(), true) : false"
            webView.evaluateJavaScript(script, in: nil, in: contentWorld) { [weak webView] result in
                if case let .success(value) = result, value as? Bool == false {
                    webView?.documentHeight = nil
                }
            }
        }

        func userContentController(_: WKUserContentController, didReceive message: WKScriptMessage) {
            if let height = message.body as? Double {
                (message.webView as? SelfSizingWebView)?.documentHeight = height
            }
        }

        /// Reports the document's height, in CSS pixels, each time it changes.
        ///
        /// - A document that overflows the viewport has its scroll height. One that doesn't is as tall as its
        ///   content's bottom edge plus the space below it, which an earlier overflow gives exactly.
        /// - The view takes the reported height, so a document that depends on the viewport's height, such as one
        ///   with a `100vh` block and a footer, would never stop growing. When resizing the viewport twice in a row
        ///   grows the document by at least as much, or shrinks it along, the script leaves out the difference
        ///   between the document and the viewport from then on.
        private static let source = """
        (() => {
            if (document.contentType === 'application/pdf') {
                return;
            }

            let spaceBelow = null;
            let last = null;
            let followedResizes = 0;
            let excess = 0;
            let reported = null;

            // The bottom edge of the body's children, and of text that overflows them without being clipped.
            const contentBottom = (body) => {
                const range = document.createRange();
                let bottom = 0;
                const include = (rect) => {
                    if (rect.width !== 0 || rect.height !== 0) {
                        bottom = Math.max(bottom, rect.bottom + window.scrollY);
                    }
                };
                const nodes = document.createTreeWalker(body, NodeFilter.SHOW_ELEMENT | NodeFilter.SHOW_TEXT, (node) => {
                    if (node.nodeType === Node.TEXT_NODE) {
                        range.selectNodeContents(node);
                        include(range.getBoundingClientRect());
                        return NodeFilter.FILTER_SKIP;
                    }
                    const clips = getComputedStyle(node).overflowY !== 'visible';
                    if (clips || node.parentNode === body) {
                        include(node.getBoundingClientRect());
                    }
                    return clips ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_SKIP;
                });
                nodes.nextNode();
                return bottom;
            };

            const measure = () => {
                const body = document.body;
                if (!body) {
                    return;
                }
                const scroller = document.scrollingElement ?? document.documentElement;
                const width = scroller.clientWidth;
                const viewport = scroller.clientHeight;
                const scrollHeight = scroller.scrollHeight;
                const bottom = contentBottom(body);

                const overflows = scrollHeight > viewport;
                if (overflows) {
                    spaceBelow = scrollHeight - bottom;
                } else if (spaceBelow === null) {
                    const style = getComputedStyle(body);
                    spaceBelow = parseFloat(style.marginBottom) + parseFloat(style.paddingBottom);
                }
                const height = overflows ? scrollHeight : Math.min(viewport, Math.round(bottom + spaceBelow));

                if (last && width !== last.width) {
                    followedResizes = 0;
                    excess = 0;
                } else if (last && viewport !== last.viewport) {
                    const resize = viewport - last.viewport;
                    const change = height - last.height;
                    const follows = resize > 0 ? overflows && change >= resize : change < 0;
                    followedResizes = follows ? followedResizes + 1 : 0;
                    if (followedResizes >= 2 || excess !== 0) {
                        excess = height - viewport;
                    }
                }
                last = { width, viewport, height };

                if (height - excess !== reported) {
                    reported = height - excess;
                    webkit.messageHandlers.\(name).postMessage(reported);
                }
            };
            globalThis.calderMeasure = measure;

            // The body can be as tall as the viewport, so observe what it contains.
            const resizes = new ResizeObserver(measure);
            const observe = () => {
                if (document.body) {
                    resizes.observe(document.body);
                    for (const child of document.body.children) {
                        resizes.observe(child);
                    }
                    measure();
                }
            };
            new MutationObserver(observe).observe(document, { childList: true, characterData: true, subtree: true });
            addEventListener('resize', measure);
            addEventListener('load', measure);
            observe();
        })();
        """
    }
#endif
