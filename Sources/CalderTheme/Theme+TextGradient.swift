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
        ///
        /// On iOS, the system's dark backgrounds are lighter in a sheet or popover, so the color is too.
        func legibleTextColor(_ color: Color) -> Color {
            guard scheme == .dark else {
                return color
            }
            #if os(iOS)
                let base = legibleTextColor(color, on: background3(at: .base))
                let elevated = legibleTextColor(color, on: background3(at: .elevated))
                return Color(uiColor: UIColor { UIColor($0.userInterfaceLevel == .elevated ? elevated : base).resolvedColor(with: $0) })
            #else
                return legibleTextColor(color, on: background3)
            #endif
        }

        /// `color`, or the first lighter one that is legible on `background` in dark mode.
        private func legibleTextColor(_ color: Color, on background: Color) -> Color {
            var environment = EnvironmentValues()
            environment.colorScheme = .dark
            let minimum = contrast == .increased ? 7 : 4.5
            return stride(from: 0, through: 1, by: 0.05).lazy
                .map { color.lighten(amount: $0) }
                .first { $0.contrastRatio(with: background, in: environment) >= minimum } ?? color
        }

        #if os(iOS)
            /// The dark ``background3`` at an interface level, with this theme's contrast.
            private func background3(at level: UIUserInterfaceLevel) -> Color {
                Color(uiColor: UIColor(background3).resolvedColor(with: UITraitCollection { traits in
                    traits.userInterfaceStyle = .dark
                    traits.userInterfaceLevel = level
                    traits.accessibilityContrast = contrast == .increased ? .high : .normal
                }))
            }
        #endif
    }
#endif
