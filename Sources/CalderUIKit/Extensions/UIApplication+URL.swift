#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)
        import Foundation
        import UIKit

        /// Extensions for `UIApplication` related to opening URLs.
        public extension UIApplication {

            /// Opens the application's settings in the Settings app.
            func openAppSettings() {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    self.open(url, options: [:], completionHandler: nil)
                }
            }

            /// Opens the App Store page for a specific application.
            /// - Parameters:
            ///   - country: The country code for the App Store (e.g., "us", "gb").
            ///   - appName: The app name as defined in App Store Connect.
            ///   - storeId: The App Store identifier for the application.
            func openAppStore(country: String, appName: String, storeId: String) {
                if let url = appStoreURL(country: country, appName: appName, storeId: storeId) {
                    self.open(url, options: [:], completionHandler: nil)
                }
            }

            /// Opens the App Store page directly to the "write a review" section for a specific application.
            /// - Parameters:
            ///   - country: The country code for the App Store (e.g., "us", "gb").
            ///   - appName: The app name as defined in App Store Connect.
            ///   - storeId: The App Store identifier for the application.
            func openAppStoreWriteReview(country: String, appName: String, storeId: String) {
                if let url = appStoreURL(country: country, appName: appName, storeId: storeId)?
                    .appending(queryItems: [URLQueryItem(name: "action", value: "write-review")]) {
                    self.open(url, options: [:], completionHandler: nil)
                }
            }

            /// Escapes each part on its own, so a "?", "#" or "/" in the name doesn't cut off the ID.
            private func appStoreURL(country: String, appName: String, storeId: String) -> URL? {
                URL(string: "https://itunes.apple.com")?
                    .appending(component: country)
                    .appending(component: "app")
                    .appending(component: appName)
                    .appending(component: "id\(storeId)")
            }
        }

    #endif

#endif
