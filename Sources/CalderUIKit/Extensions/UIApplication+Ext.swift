#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)
        import Foundation
        import UIKit

        public extension UIApplication {

            /// The application's bundle identifier.
            var bundleId: String {
                Bundle.main.bundleIdentifier ?? ""
            }

            /// The name the system shows for the application: `CFBundleDisplayName`, or `CFBundleName` when the
            /// application has no display name. Empty when it has neither.
            var displayName: String {
                let bundle = Bundle.main
                return bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                    ?? bundle.object(forInfoDictionaryKey: kCFBundleNameKey as String) as? String
                    ?? ""
            }

            /// The application's build version, exactly as in `CFBundleVersion`, such as "42" or "1.2.3".
            /// Empty when the application has none.
            var buildVersion: String {
                Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String ?? ""
            }

            /// The application's current build number, or 0 when `CFBundleVersion` isn't a single integer.
            ///
            /// Deprecated because a build version can have several parts, such as "1.2.3", which this property
            /// reports as 0.
            @available(*, deprecated, message: "Use buildVersion instead. This property is 0 for a build such as 1.2.3.")
            var buildNumber: Int64 {
                let value = Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String
                return value.flatMap(Int64.init) ?? 0
            }

            /// The application's current version number.
            var version: String {
                Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
            }

            /// A boolean indicating whether the application is running tests.
            var isRunningTests: Bool {
                NSClassFromString("XCTestCase") != nil
            }

            /// A boolean indicating whether the application is running on a simulator.
            ///
            /// Deprecated because `UIDevice.isSimulator` reports the same value without needing an application instance.
            @available(*, deprecated, message: "Use UIDevice.isSimulator instead.")
            var isSimulator: Bool {
                UIDevice.isSimulator
            }

            /// A boolean indicating whether the application is running as a Mac Catalyst app.
            ///
            /// Deprecated because `UIDevice.isCatalyst` reports the same value without needing an application instance.
            @available(*, deprecated, message: "Use UIDevice.isCatalyst instead.")
            var isMacCatalyst: Bool {
                UIDevice.isCatalyst
            }
        }

        #if !os(tvOS)
            public extension UIApplication {
                /// Returns the current user interface orientation of the application.
                ///
                /// The orientation comes from the foreground-active window scene, starting with the one in use. While no
                /// scene is active, such as during launch or while Control Center is open, it comes from a visible
                /// inactive one, and otherwise from any connected window scene. If you have a view, read
                /// `view.window?.windowScene` instead.
                /// - Returns: The scene's `interfaceOrientation`, or `.unknown` if no window scene is connected.
                func appInterfaceOrientation() -> UIInterfaceOrientation {
                    SceneLookup.foregroundActiveOrAny(in: connectedScenes.compactMap { $0 as? UIWindowScene })?.interfaceOrientation ?? .unknown
                }
            }
        #endif

        public extension UIApplication {
            /// Formerly suspended the current application through a private `UIApplication` selector.
            ///
            /// UIKit has no public API to suspend an app, and private selectors risk App Review rejection.
            /// This method now does nothing. Let the user leave the app instead.
            @available(*, deprecated, message: "UIKit has no public API to suspend an app. This method does nothing; let the user leave the app instead.")
            func suspendApplication() {}

            /// Exits the application after a specified delay with an optional exit code.
            ///
            /// The delay no longer blocks the main thread, and the application is no longer suspended first.
            /// Apple's guidelines discourage apps from terminating themselves.
            /// - Parameters:
            ///   - value: The time in seconds to wait before exiting. Defaults to 1.0 seconds.
            ///   - code: The exit code to use. Defaults to 0.
            @available(*, deprecated, message: "Apps shouldn't terminate themselves. Present an explanation and let the user leave the app instead.")
            func exitApplication(_ value: TimeInterval = 1.0, code: Int32 = 0) {
                Task {
                    try? await Task.sleep(for: .seconds(max(0, value)))
                    exit(code)
                }
            }
        }

    #endif

#endif
