#if canImport(SwiftUI)
    import CalderSwiftUI
    import SwiftUI

    extension Theme {

        /// A gradient for text and outlines drawn in `color`, one of this theme's colors, directly on a background.
        ///
        /// In light mode it darkens towards the bottom. In dark mode it lightens instead, and it starts from a lighter
        /// color when `color` is too dark to read on ``background3``, the lightest default background: the contrast
        /// ratio is at least 4.5, or 7 with increased contrast. `color` itself can't be lighter, because it's also
        /// the fill behind white text.
        func textGradient(_ color: Color) -> LinearGradient {
            guard scheme == .dark else {
                return LinearGradient(darken: color)
            }
            var environment = EnvironmentValues()
            environment.colorScheme = .dark
            let minimum = contrast == .increased ? 7 : 4.5
            let legible = stride(from: 0, through: 1, by: 0.05).lazy
                .map { color.lighten(amount: $0) }
                .first { $0.contrastRatio(with: background3, in: environment) >= minimum }
            return LinearGradient(lighten: legible ?? color)
        }
    }
#endif
