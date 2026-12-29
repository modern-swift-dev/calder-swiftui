#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if canImport(UIKit) && canImport(WebKit) && !os(watchOS)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit
        import WebKit

        @Suite(.serialized)
        @MainActor struct SelfSizingWebViewTests {

            // MARK: - Initialization Tests

            @Test func `init with frame`() {
                let frame = CGRect(x: 0, y: 0, width: 320, height: 480)
                let config = WKWebViewConfiguration()
                let webView = SelfSizingWebView(frame: frame, configuration: config)
                #expect(webView.frame == frame)
            }

            @Test func `init with zero frame`() {
                let frame = CGRect.zero
                let config = WKWebViewConfiguration()
                let webView = SelfSizingWebView(frame: frame, configuration: config)
                #expect(webView.frame == frame)
            }

            // MARK: - lastContentSize Tests

            @Test func `last content size initially matches the scroll view`() {
                let config = WKWebViewConfiguration()
                let webView = SelfSizingWebView(frame: .zero, configuration: config)
                #expect(webView.lastContentSize == webView.scrollView.contentSize)
            }

            // MARK: - intrinsicContentSize Tests

            @Test func `intrinsic content size matches last content size`() {
                let config = WKWebViewConfiguration()
                let webView = SelfSizingWebView(frame: CGRect(x: 0, y: 0, width: 200, height: 300), configuration: config)
                #expect(webView.intrinsicContentSize == webView.lastContentSize)
            }

            // MARK: - contentSizeChanged Tests

            @Test func `content size changed custom callback`() {
                let config = WKWebViewConfiguration()
                let webView = SelfSizingWebView(frame: .zero, configuration: config)

                var callbackCalled = false
                var receivedSize: CGSize = .zero

                webView.contentSizeChanged = { size in
                    callbackCalled = true
                    receivedSize = size
                }

                // Manually call the callback to test it
                webView.contentSizeChanged(CGSize(width: 200, height: 300))

                #expect(callbackCalled == true)
                #expect(receivedSize.width == 200)
                #expect(receivedSize.height == 300)
            }

            @Test func `loaded content size updates the last content size`() async throws {
                let webView = SelfSizingWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 480), configuration: WKWebViewConfiguration())
                var reportedSizes: [CGSize] = []
                webView.contentSizeChanged = { reportedSizes.append($0) }

                webView.loadHTMLString(
                    "<html><head><meta name='viewport' content='width=device-width'></head><body style='margin:0'><div style='height:2000px'></div></body></html>",
                    baseURL: nil
                )
                // Allow for WebKit's slow first start on a newly created CI simulator; the loop exits as soon as the page lays out.
                let deadline = ContinuousClock.now + .seconds(60)
                while webView.lastContentSize.height < 2000, ContinuousClock.now < deadline {
                    try await Task.sleep(for: .milliseconds(100))
                }

                #expect(webView.lastContentSize.height == 2000)
                #expect(webView.intrinsicContentSize == webView.lastContentSize)
                #expect(reportedSizes.last == webView.lastContentSize)
            }

            // MARK: - Following the document's height

            /// Pages without a document type load in quirks mode, where the body is as tall as the viewport.
            private nonisolated static let documentTypes = ["<!DOCTYPE html>", ""]

            private static func page(_ body: String, documentType: String = "<!DOCTYPE html>", style: String = "") -> String {
                """
                \(documentType)<html><head><meta name='viewport' content='width=device-width, initial-scale=1'>
                <style>body { margin: 0 } \(style)</style></head><body>\(body)</body></html>
                """
            }

            @Test(.timeLimit(.minutes(2)), arguments: documentTypes)
            func `the height follows content collapsed by a script`(documentType: String) async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page("<div id='box' style='height:2000px'></div>", documentType: documentType), baseURL: nil)
                #expect(try await host.reaches(height: 2000))

                try await host.webView.evaluateJavaScript("document.getElementById('box').style.height = '300px'; 0")

                #expect(try await host.reaches(height: 300))
                #expect(host.webView.lastContentSize.height == 300)

                try await host.webView.evaluateJavaScript("document.getElementById('box').style.height = '900px'; 0")

                #expect(try await host.reaches(height: 900))
            }

            /// 40 lines of 20 points.
            private static let longText = "<div style='font-size:10px;line-height:20px'>\(String(repeating: "Text<br>", count: 40))</div>"

            @Test(.timeLimit(.minutes(2)), arguments: documentTypes)
            func `the height leaves out text clipped by a collapsed panel`(documentType: String) async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(
                    Self.page("<div style='height:100px'></div><div id='panel' style='overflow:hidden'>\(Self.longText)</div>", documentType: documentType),
                    baseURL: nil
                )
                #expect(try await host.reaches(height: 900))

                try await host.webView.evaluateJavaScript("document.getElementById('panel').style.maxHeight = '0'; 0")

                #expect(try await host.reaches(height: 100))
            }

            @Test(.timeLimit(.minutes(2))) func `the height follows text that overflows its container`() async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page("<div style='height:200px'><div id='text'>\(Self.longText)</div></div>"), baseURL: nil)
                #expect(try await host.reaches(height: 800))

                try await host.webView.evaluateJavaScript(
                    "document.getElementById('text').innerHTML = \"<div style='font-size:10px;line-height:20px'>\" + 'Text<br>'.repeat(20) + '</div>'; 0"
                )

                #expect(try await host.reaches(height: 400))
            }

            @Test(.timeLimit(.minutes(2)), arguments: documentTypes)
            func `the height follows a shorter page`(documentType: String) async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page("<div style='height:2000px'></div>", documentType: documentType), baseURL: nil)
                #expect(try await host.reaches(height: 2000))

                host.webView.loadHTMLString(
                    Self.page("<p>Short</p>", documentType: documentType, style: "body { margin: 10px } p { margin: 0 0 30px; height: 150px }"),
                    baseURL: nil
                )

                // 10 points above the paragraph and 30 below it.
                #expect(try await host.reaches(height: 190))
            }

            @Test(.timeLimit(.minutes(2)), arguments: documentTypes)
            func `the height follows text that needs fewer lines at a larger width`(documentType: String) async throws {
                let host = HostedWebView()
                // Ten boxes of 100 points: three rows of four at 400 points, two rows of eight at 800 points.
                let boxes = String(repeating: "<span style='display:inline-block;width:100px;height:100px;vertical-align:top'></span>", count: 10)
                host.webView.loadHTMLString(Self.page("<div style='font-size:0'>\(boxes)</div>", documentType: documentType), baseURL: nil)
                #expect(try await host.reaches(height: 300))

                host.width = 800

                #expect(try await host.reaches(height: 200))
            }

            @Test(.timeLimit(.minutes(2))) func `the height follows the zoom scale`() async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page("<div style='height:500px'></div>"), baseURL: nil)
                #expect(try await host.reaches(height: 500))

                #expect(try await host.reaches(height: 1000, zoomScale: 2))
                #expect(try await host.reaches(height: 500, zoomScale: 1))
            }

            @Test(.timeLimit(.minutes(2)), arguments: ["position:absolute; top:0; width:100%", "height:100%"])
            func `the height follows growing content that overflows its container`(style: String) async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(
                    Self.page("<div style='height:200px'><div style='\(style)'><div id='box' style='height:100px'></div></div></div>"),
                    baseURL: nil
                )
                #expect(try await host.reaches(height: 200))

                try await host.webView.evaluateJavaScript("document.getElementById('box').style.height = '700px'; 0")

                #expect(try await host.reaches(height: 700))
            }

            @Test(.timeLimit(.minutes(2))) func `web views that share a configuration follow their own content`() async throws {
                let configuration = WKWebViewConfiguration()
                let first = HostedWebView(configuration: configuration)
                let second = HostedWebView(configuration: configuration)

                first.webView.loadHTMLString(Self.page("<div style='height:300px'></div>"), baseURL: nil)
                second.webView.loadHTMLString(Self.page("<div style='height:700px'></div>"), baseURL: nil)

                #expect(try await first.reaches(height: 300))
                #expect(try await second.reaches(height: 700))
            }

            @Test(.timeLimit(.minutes(2))) func `the height still grows after the app removes every user script`() async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page("<div style='height:300px'></div>"), baseURL: nil)
                #expect(try await host.reaches(height: 300))

                host.webView.configuration.userContentController.removeAllUserScripts()
                host.webView.loadHTMLString(Self.page("<div style='height:700px'></div>"), baseURL: nil)

                #expect(try await host.reaches(height: 700))
            }

            @Test(.timeLimit(.minutes(2))) func `a PDF after a page has the height of the scroll view's content`() async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page("<div style='height:300px'></div>"), baseURL: nil)
                #expect(try await host.reaches(height: 300))
                let pdf = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 400, height: 900)).pdfData { $0.beginPage() }

                host.webView.load(pdf, mimeType: "application/pdf", characterEncodingName: "", baseURL: try #require(URL(string: "about:blank")))

                #expect(try await host.settledHeight() == host.webView.scrollView.contentSize.height)
                #expect(host.webView.frame.height > 800)
            }

            @Test(.timeLimit(.minutes(2)), arguments: [
                "<div style='height:100vh'></div><p style='margin:0;height:50px'>x</p>",
                "<div style='height:200vh'></div><p style='margin:0;height:50px'>x</p>",
                "<div style='height:50vh'></div><p style='margin:0;height:50px'>x</p>",
                "<style>html, body, div { height: 100% }</style><div></div><p style='margin:0;height:50px'>x</p>"
            ])
            func `a page with viewport-relative heights settles`(body: String) async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page(body), baseURL: nil)

                let height = try await host.settledHeight()

                #expect((50 ... 1000).contains(try #require(height)))
            }

            @Test(.timeLimit(.minutes(2))) func `a page with viewport-relative heights still follows its content`() async throws {
                let host = HostedWebView()
                host.webView.loadHTMLString(Self.page("<div style='height:100vh'></div><p id='box' style='margin:0;height:50px'>x</p>"), baseURL: nil)
                let height = try #require(try await host.settledHeight())

                try await host.webView.evaluateJavaScript("document.getElementById('box').style.height = '350px'; 0")
                #expect(try await host.reaches(height: height + 300))
                #expect(try await host.settledHeight() == height + 300)

                try await host.webView.evaluateJavaScript("document.getElementById('box').style.height = '50px'; 0")
                #expect(try await host.reaches(height: height))
                #expect(try await host.settledHeight() == height)
            }
        }
    #endif

#endif
