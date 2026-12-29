#if canImport(Darwin)
    #if canImport(UIKit) && canImport(WebKit)

        import Foundation
        import UIKit
        import WebKit

        /// A self-sizing webview that will invalidate it's intrinsic content size
        /// to the content.
        ///
        /// The height follows the page's document up and down. A page that grows with the view, such as one with a
        /// `100vh` block and a footer, settles after a few updates, and the part that doesn't fit scrolls.
        ///
        /// To measure the document, the view adds a user script and a message handler to the configuration's
        /// `userContentController`, in their own content world. Without that script, for example after
        /// `removeAllUserScripts()`, the view has its scroll view's content height, which doesn't shrink.
        ///
        /// Subclasses can override `intrinsicContentSize`, for example to cap the height.
        open class SelfSizingWebView: WKWebView {

            /// The last known content size
            public private(set) var lastContentSize: CGSize = .zero {
                didSet {
                    invalidateIntrinsicContentSize()
                    setNeedsUpdateConstraints()
                    setNeedsLayout()
                    contentSizeChanged(lastContentSize)
                }
            }

            /// The height of the page's document in CSS pixels, or `nil` when the page doesn't report one.
            var documentHeight: CGFloat? {
                didSet {
                    contentSizeDidChange()
                }
            }

            /// Observes the scroll view's content size.
            private var contentSizeObservation: NSKeyValueObservation?

            /// The pending trailing update that applies the latest content size after a throttling interval.
            private var pendingContentSizeUpdate: Task<Void, Never>?

            /// The callback for the parent, in case they need to do something when the size changes
            public var contentSizeChanged: (CGSize) -> Void = { _ in }

            /// The Constructor
            override public init(frame: CGRect, configuration: WKWebViewConfiguration) {
                super.init(frame: frame, configuration: configuration)
                configure()
            }

            /// Another constructor
            public required init?(coder: NSCoder) {
                super.init(coder: coder)
                configure()
            }

            /// The web content's size, as last recorded in ``lastContentSize``.
            ///
            /// The view follows content size changes at most once every half second and ends on the latest size.
            override open var intrinsicContentSize: CGSize {
                lastContentSize
            }

            private func configure() {
                lastContentSize = scrollView.contentSize
                contentSizeObservation = scrollView.observe(\.contentSize, options: .new) { [weak self] _, _ in
                    // UIKit changes scroll view content sizes on the main thread.
                    MainActor.assumeIsolated {
                        guard let self else {
                            return
                        }
                        self.contentSizeDidChange()
                        if self.documentHeight != nil {
                            DocumentHeightReporter.measure(in: self)
                        }
                    }
                }
                DocumentHeightReporter.install(in: configuration.userContentController)
            }

            /// Applies content size changes at most once every half second, ending with the latest size.
            private func contentSizeDidChange() {
                guard pendingContentSizeUpdate == nil else {
                    return
                }
                applyContentSize()
                pendingContentSizeUpdate = Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(500))
                    self?.pendingContentSizeUpdate = nil
                    self?.applyContentSize()
                }
            }

            private func applyContentSize() {
                var size = scrollView.contentSize
                if let documentHeight {
                    size.height = documentHeight * scrollView.zoomScale
                }
                if size != lastContentSize {
                    lastContentSize = size
                }
            }

        }
    #endif

#endif
