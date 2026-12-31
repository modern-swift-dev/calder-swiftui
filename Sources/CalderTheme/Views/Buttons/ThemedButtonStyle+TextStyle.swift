#if canImport(SwiftUI)
    import Foundation
    import SwiftUI

    public extension ThemedButtonStyle {

        /// Defines the text styles available for `ThemedButtonStyle`.
        enum TextStyle: String, CaseIterable {

            /// The largest text style, with the title 2 font.
            case veryProminent

            /// A prominent text style, with the semibold headline font. It has the size of ``medium``.
            case prominent

            /// A large text style, with the title 3 font.
            case large

            /// The standard, medium-sized text style, commonly used for most buttons.
            case medium

            /// The smallest text style, often used for less prominent actions like "forgot password" links.
            case small

            /// Returns the `Font` corresponding to the text style for a given theme.
            /// - Parameter theme: The `Theme` object to retrieve font definitions from.
            /// - Returns: The `Font` for the specified text style.
            public func getFont(for theme: Theme) -> Font {
                switch self {
                    case .veryProminent:
                        .title2
                    case .prominent:
                        .headline
                    case .large:
                        .title3
                    case .medium:
                        .body
                    case .small:
                        .caption
                }
            }
        }

    }

#endif
