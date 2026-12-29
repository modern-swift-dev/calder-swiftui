#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import Foundation
    import SFSafeSymbols
    import SwiftUI

    public extension ThemedToggleButtonStyle {
        /// Defines the available visual variants for `ThemedToggleButtonStyle`.
        enum Variant {
            /// Primary filled style.
            case primary
            /// Secondary outlined style.
            case secondary
            /// Tertiary transparent style.
            case tertiary
            /// Pill-shaped filled style.
            case pill
            /// Link-style transparent text-only.
            case link
            /// Round circular style.
            case round

            /// The padding to apply inside the toggle for each variant.
            @MainActor public var padding: EdgeInsets {
                switch self {
                    case .primary,
                         .secondary,
                         .tertiary:
                        .init(vertical: .spacingSmall, horizontal: .spacingMedium)
                    case .pill:
                        .init(vertical: .xs, horizontal: .spacingMedium)
                    case .link:
                        .init(vertical: .xxxs, horizontal: 0)
                    case .round:
                        .init(all: .xs)
                }
            }

            /// Returns the foreground shape style for the given state.
            /// - Parameters:
            ///   - theme: The current theme.
            ///   - state: Whether the toggle is on, off, or mixed.
            ///   - enabled: Whether the toggle is enabled.
            /// - Returns: A shape style for the foreground.
            @MainActor func foregroundShapeStyle(theme: Theme, state: ToggleState, enabled: Bool) -> AnyShapeStyle {
                AnyShapeStyle(foregroundColor(theme: theme, state: state, enabled: enabled))
            }

            /// The shape used as the background/cutout for this variant.
            /// - Returns: A shape instance.
            @MainActor func backgroundShape() -> AnyShape {
                let shape: any Shape = switch self {
                    case .primary,
                         .secondary:
                        RoundedRectangle(cornerRadius: .xxs)
                    case .tertiary,
                         .link:
                        Rectangle()
                    case .round:
                        Circle()
                    case .pill:
                        Capsule()
                }
                return AnyShape(shape)
            }

            /// Computes the opacity to apply based on toggle state.
            /// - Parameters:
            ///   - isOn: Whether the toggle is on.
            ///   - enabled: Whether the toggle is enabled.
            /// - Returns: A CGFloat opacity value.
            @MainActor func opacity(isOn: Bool, enabled: Bool) -> CGFloat {
                if isOn {
                    return enabled ? 1.0 : 0.5
                }
                return enabled ? 1 : 0.5
            }

            /// Determines the foreground color for this variant.
            /// - Parameters:
            ///   - theme: The theme for color values.
            ///   - state: Whether the toggle is on, off, or mixed.
            ///   - enabled: Whether toggle is enabled.
            /// - Returns: A Color for the foreground.
            @MainActor func foregroundColor(theme: Theme, state: ToggleState, enabled: Bool) -> Color {
                switch (state, self) {
                    case (.on, .primary),
                         (.on, .round),
                         (.on, .pill):
                        enabled ? theme.textOverPrimary : theme.primary
                    case (.on, _),
                         (.mixed, _):
                        theme.primary
                    case (.off, _):
                        theme.text2.opacity(enabled ? 1 : 0.75)
                }
            }

            /// Builds the background view for this variant.
            /// - Parameters:
            ///   - theme: The theme instance.
            ///   - state: Whether the toggle is on, off, or mixed.
            ///   - enabled: Whether toggle is enabled.
            /// - Returns: A SwiftUI view for the background.
            @MainActor @ViewBuilder func backgroundView(theme: Theme, state: ToggleState, enabled: Bool) -> some View {
                let accent = enabled ? theme.primary : theme.primary.opacity(0.5)
                // The fill alone can have the color of the page, so an outline shows where the toggle is.
                let outline = enabled ? theme.text3 : theme.text3.opacity(0.5)
                switch (state, self) {
                    case (.mixed, _):
                        backgroundShape()
                            .stroke(accent, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            // A label without padding would touch the outline.
                            .padding(.horizontal, padding.leading == 0 ? -.xxs : 0)
                    case (_, .tertiary),
                         (_, .link):
                        Color.clear
                    case (.on, .secondary):
                        backgroundShape()
                            .stroke(accent, lineWidth: 1)
                    case (.on, _):
                        backgroundShape()
                            .fill(accent)
                    case (.off, .secondary):
                        backgroundShape()
                            .stroke(outline, lineWidth: 1)
                    case (.off, _):
                        backgroundShape()
                            .fill(theme.background3)
                            .stroke(outline, lineWidth: 1)
                }
            }
        }
    }

#endif
