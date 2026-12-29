#if canImport(WebKit) && (os(iOS) || os(macOS) || targetEnvironment(macCatalyst) || os(visionOS))
    import CalderUIKit
    import Foundation
    import Testing
    import WebKit

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct WKWebViewCacheTests {

        private func makeCookie() throws -> HTTPCookie {
            try #require(HTTPCookie(properties: [
                .name: "calder-test",
                .value: "1",
                .domain: "example.com",
                .path: "/",
                .expires: Date(timeIntervalSinceNow: 3600)
            ]))
        }

        @Test func `clear caches on a web view clears its own data store`() async throws {
            let configuration = WKWebViewConfiguration()
            configuration.websiteDataStore = .nonPersistent()
            let webView = WKWebView(frame: .zero, configuration: configuration)
            await webView.configuration.websiteDataStore.httpCookieStore.setCookie(try makeCookie())
            #expect(await webView.configuration.websiteDataStore.httpCookieStore.getAllCookies().count == 1)

            await webView.clearCaches()

            #expect(await webView.configuration.websiteDataStore.httpCookieStore.getAllCookies().isEmpty)
        }

        @Test func `static clear caches clears the default data store`() async throws {
            let store = WKWebsiteDataStore.default()
            await store.httpCookieStore.setCookie(try makeCookie())
            #expect(await store.httpCookieStore.getAllCookies().contains { $0.name == "calder-test" })

            await WKWebView.clearCaches()

            #expect(await store.httpCookieStore.getAllCookies().isEmpty)
        }

        // MARK: - Shared URL cache

        /// Caches a response in the shared URL cache and checks that `URLSession.shared` serves it from there.
        private func cacheResponse(at path: String) async throws -> URLRequest {
            let url = try #require(URL(string: "https://calder.invalid/\(path)"))
            // `calder.invalid` can't be resolved, so a response can only come from the cache.
            let request = URLRequest(url: url, cachePolicy: .returnCacheDataDontLoad)
            let response = try #require(HTTPURLResponse(
                url: url,
                statusCode: 200,
                httpVersion: "HTTP/1.1",
                headerFields: ["Cache-Control": "public, max-age=3600", "Content-Type": "text/plain"]
            ))
            URLCache.shared.storeCachedResponse(CachedURLResponse(response: response, data: Data("private".utf8)), for: request)
            let (data, _) = try await URLSession.shared.data(for: request)
            #expect(data == Data("private".utf8))
            return request
        }

        private func expectNotCached(_ request: URLRequest, sourceLocation: SourceLocation = #_sourceLocation) async {
            #expect(URLCache.shared.cachedResponse(for: request) == nil, sourceLocation: sourceLocation)
            await #expect(throws: URLError.self, sourceLocation: sourceLocation) {
                try await URLSession.shared.data(for: request)
            }
        }

        @Test func `static clear caches clears the shared URL cache`() async throws {
            let request = try await cacheResponse(at: "static")

            await WKWebView.clearCaches()

            await expectNotCached(request)
        }

        @Test func `clear caches on a web view clears the shared URL cache`() async throws {
            let configuration = WKWebViewConfiguration()
            configuration.websiteDataStore = .nonPersistent()
            let webView = WKWebView(frame: .zero, configuration: configuration)
            let request = try await cacheResponse(at: "instance")

            await webView.clearCaches()

            await expectNotCached(request)
        }
    }
#endif
