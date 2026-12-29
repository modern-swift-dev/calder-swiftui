#if canImport(SwiftUI) && !os(watchOS)
    import SwiftUI

    #if canImport(UIKit)
        import UIKit
    #else
        import AppKit
    #endif

    extension Color {

        /// Returns a dynamic gray, like a system or asset color, with a level for each appearance.
        static func adaptiveGray(light: CGFloat, dark: CGFloat) -> Color {
            #if canImport(UIKit)
                Color(uiColor: UIColor { traits in
                    let level = traits.userInterfaceStyle == .dark ? dark : light
                    return UIColor(red: level, green: level, blue: level, alpha: 1)
                })
            #else
                Color(nsColor: NSColor(name: nil) { appearance in
                    let level = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
                    return NSColor(srgbRed: level, green: level, blue: level, alpha: 1)
                })
            #endif
        }

        /// Resolves on the main actor because AppKit-backed colors resolve against `NSAppearance`.
        @MainActor func resolve(in scheme: ColorScheme) -> Color.Resolved {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            return resolve(in: environment)
        }
    }
#endif
