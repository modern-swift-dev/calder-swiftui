#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if !os(macOS) && !os(watchOS) && canImport(UIKit)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit

        @Suite(.serialized)
        @MainActor struct UIApplicationExtTests {

            // MARK: - bundleId Tests

            @Test func `bundle id reads the main bundle`() {
                #expect(UIApplication.shared.bundleId == Bundle.main.bundleIdentifier ?? "")
            }

            // MARK: - displayName Tests

            @Test func `display name reads the main bundle`() {
                let expected = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                    ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
                #expect(UIApplication.shared.displayName == expected)
            }

            @Test func `display name falls back to the bundle name`() throws {
                try withInfoDictionary(["CFBundleDisplayName": nil, "CFBundleName": "Short Name"]) {
                    #expect(UIApplication.shared.displayName == "Short Name")
                }
                try withInfoDictionary(["CFBundleDisplayName": "Display Name", "CFBundleName": "Short Name"]) {
                    #expect(UIApplication.shared.displayName == "Display Name")
                }
            }

            // MARK: - App Store links

            @Test(arguments: [
                ("What's Up? Pro", "https://itunes.apple.com/ca/app/What's%20Up%3F%20Pro/id123"),
                ("C# Notes", "https://itunes.apple.com/ca/app/C%23%20Notes/id123"),
                ("Either/Or", "https://itunes.apple.com/ca/app/Either%2FOr/id123"),
                ("100% Café", "https://itunes.apple.com/ca/app/100%25%20Caf%C3%A9/id123")
            ])
            func `App Store links keep the ID and action for any name`(name: String, page: String) {
                let opened = openedURL { $0.openAppStore(country: "ca", appName: name, storeId: "123") }
                #expect(opened == page)
                let review = openedURL { $0.openAppStoreWriteReview(country: "ca", appName: name, storeId: "123") }
                #expect(review == page + "?action=write-review")
            }

            /// Stands in for the application, which doesn't exist in the test process, and records the URL it's asked to
            /// open.
            private final class URLRecorder: NSObject {
                private(set) var opened: URL?

                @objc(openURL:options:completionHandler:)
                func open(_ url: URL, options _: NSDictionary, completionHandler _: AnyObject?) {
                    opened = url
                }
            }

            /// Returns the URL `body` asks the system to open, without opening it.
            private func openedURL(_ body: (UIApplication) -> Void) -> String? {
                let recorder = URLRecorder()
                body(unsafeBitCast(recorder, to: UIApplication.self))
                return recorder.opened?.absoluteString
            }

            /// Runs `body` while the bundles report `values` for the keys in it.
            private func withInfoDictionary(_ values: [String: String?], _ body: () -> Void) throws {
                let selector = #selector(Bundle.object(forInfoDictionaryKey:))
                let method = try #require(class_getInstanceMethod(Bundle.self, selector))
                typealias Original = @convention(c) (AnyObject, Selector, NSString) -> AnyObject?
                let original = unsafeBitCast(method_getImplementation(method), to: Original.self)
                let object: @convention(block) (AnyObject, NSString) -> AnyObject? = { bundle, key in
                    values[key as String].map { $0 as NSString? } ?? original(bundle, selector, key)
                }
                let replacement = try #require(MethodReplacement(Bundle.self, selector, with: object))
                defer { replacement.restore() }
                body()
            }

            // MARK: - buildNumber Tests

            @Test func `build version is the bundle version as text`() throws {
                try withInfoDictionary(["CFBundleVersion": "1.2.3"]) {
                    #expect(UIApplication.shared.buildVersion == "1.2.3")
                }
                try withInfoDictionary(["CFBundleVersion": nil]) {
                    #expect(UIApplication.shared.buildVersion.isEmpty)
                }
            }

            @available(*, deprecated)
            @Test func `deprecated build number keeps its value`() throws {
                try withInfoDictionary(["CFBundleVersion": "42"]) {
                    #expect(UIApplication.shared.buildNumber == 42)
                }
                try withInfoDictionary(["CFBundleVersion": "1.2.3"]) {
                    #expect(UIApplication.shared.buildNumber == 0)
                }
            }

            // MARK: - version Tests

            @Test func `version reads the main bundle`() {
                let expected = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
                #expect(UIApplication.shared.version == expected)
            }

            @Test func `version is not empty`() {
                let version = UIApplication.shared.version
                // Version may be "0.0.0" if not set in bundle
                #expect(!version.isEmpty)
            }

            // MARK: - isRunningTests Tests

            @Test func `is running tests is true when running tests`() {
                let isRunning = UIApplication.shared.isRunningTests
                #expect(isRunning == true)
            }

            // MARK: - Deprecated environment checks

            @available(*, deprecated)
            @Test func `deprecated is simulator and is mac catalyst forward to UIDevice`() {
                #expect(UIApplication.shared.isSimulator == UIDevice.isSimulator)
                #expect(UIApplication.shared.isMacCatalyst == UIDevice.isCatalyst)
            }

            // MARK: - appInterfaceOrientation Tests

            #if !os(tvOS)
                @Test func `app interface orientation is unknown without a window scene`() {
                    let application = UIApplication.shared
                    let hasWindowScene = application.connectedScenes.contains { $0 is UIWindowScene }
                    if !hasWindowScene {
                        #expect(application.appInterfaceOrientation() == .unknown)
                    }
                }
            #endif
        }
    #endif

#endif
