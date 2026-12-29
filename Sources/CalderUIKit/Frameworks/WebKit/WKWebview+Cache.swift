#if canImport(Darwin)
    #if canImport(WebKit)
        import Combine
        import Foundation
        import WebKit

        public extension WKWebView {

            /// Clears the default website data store, the shared cookie storage, and the shared URL cache.
            ///
            /// Web views that use their own data store, such as a non-persistent one, keep their data; call
            /// ``clearCaches()`` on such a web view instead.
            static func clearCaches() async {
                await WKWebsiteDataStore.default().clear()
                await clearSharedCaches()
            }

            /// Clears the data store this web view uses, the shared cookie storage, and the shared URL cache.
            ///
            /// The data store is the one in the web view's `configuration.websiteDataStore`, which is the default
            /// store unless the configuration supplied another one.
            @MainActor func clearCaches() async {
                await configuration.websiteDataStore.clear()
                await Self.clearSharedCaches()
            }

            private static func clearSharedCaches() async {
                HTTPCookieStorage.shared.removeCookies(since: Date(timeIntervalSince1970: 0.0))
                // `removeCachedResponses(since:)` leaves responses in the cache, whatever the date.
                URLCache.shared.removeAllCachedResponses()
                // The cache empties its file in the background, and a lookup before that brings the response back.
                // Flushing the session waits for it.
                await URLSession.shared.flush()
            }
        }

        public extension WKWebsiteDataStore {

            /// Clear the DataStore
            func clear() async {
                await removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: Date(timeIntervalSince1970: 0.0))
                await httpCookieStore.deleteAllCookies()
            }
        }

        public extension WKHTTPCookieStore {

            /// Returns every cookie in the store.
            ///
            /// - Returns: The cookies, in the order WebKit reports them.
            func getAllCookies() async -> [HTTPCookie] {
                await withCheckedContinuation { continuation in
                    self.getAllCookies { cookies in
                        continuation.resume(returning: cookies)
                    }
                }
            }

            /// Clear the Cookie Store
            func deleteAllCookies() async {
                let cookies = await getAllCookies()
                for cookie in cookies {
                    await deleteCookie(cookie)
                }
            }
        }

    #endif

#endif
