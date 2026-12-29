#if canImport(SwiftUI)
    import CalderSwiftUI
    import SwiftUI

    extension Theme {

        /// A gradient for text and outlines drawn in `color`, one of this theme's colors, directly on a background.
        ///
        /// It starts from ``legibleTextColor(_:)`` and darkens towards the bottom in light mode, and lightens in dark mode.
        func textGradient(_ color: Color) -> LinearGradient {
            let start = legibleTextColor(color)
            return scheme == .dark ? LinearGradient(lighten: start) : LinearGradient(darken: start)
        }

        /// The color for text in `color`, one of this theme's colors, directly on a background.
        ///
        /// In dark mode it's lighter than `color` when that is too dark to read on ``background3``, the lightest
        /// default background: the contrast ratio is at least 4.5, or 7 with increased contrast. `color` itself can't
        /// be lighter, because it's also the fill behind white text.
        func legibleTextColor(_ color: Color) -> Color {
            guard scheme == .dark else {
                return color
            }
            var environment = EnvironmentValues()
            environment.colorScheme = .dark
            let minimum = contrast == .increased ? 7 : 4.5
            return stride(from: 0, through: 1, by: 0.05).lazy
                .map { color.lighten(amount: $0) }
                .first { $0.contrastRatio(with: background3, in: environment) >= minimum } ?? color
        }
    }
#endif
