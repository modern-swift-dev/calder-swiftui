#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import Foundation
    import SwiftUI

    /// A customizable button style for toolbar and navigation bar buttons.
    ///
    /// `BarButtonStyle` provides a consistent button appearance across the app with multiple visual variants.
    /// It automatically applies theme colors, handles pressed and disabled states, and supports various
    /// button types from simple text buttons to filled capsule buttons.
    ///
    /// ## Variants
    /// - `.title`: Headline text button for prominent actions
    /// - `.regular`: Standard text button for common actions
    /// - `.primary`: Filled capsule button with primary color
    /// - `.secondary`: Outlined capsule button with primary color border
    /// - `.destructive`: Filled capsule button with error/destructive color
    ///
    /// ## Features
    /// - Theme-aware coloring for all variants
    /// - Error color for buttons with the `.destructive` role: `.primary` looks like `.destructive`, and the other
    ///   variants use it for their text and outline
    /// - Automatic opacity adjustment for pressed and disabled states
    /// - Variant-specific padding and typography
    /// - Background styles ranging from transparent to filled capsules
    /// - A ring around the focused button on tvOS, and a highlight when looked at on visionOS
    ///
    /// ## Example
    /// ```swift
    /// Button("Save") { save() }
    ///     .buttonStyle(BarButtonStyle(variant: .primary))
    ///
    /// Button("Cancel") { cancel() }
    ///     .buttonStyle(BarButtonStyle(variant: .secondary))
    /// ```
    public struct BarButtonStyle: ButtonStyle {

        /// Defines the visual appearance variants for bar buttons.
        public enum Variant {
            /// Headline text button for prominent title-level actions.
            case title
            /// Standard text button with minimal styling.
            case regular
            /// Filled capsule button using the primary theme color.
            case primary
            /// Outlined capsule button with primary color border.
            case secondary
            /// Filled capsule button using the error/destructive color.
            case destructive

            /// Returns the font style for the button variant.
            var font: Font {
                switch self {
                    case .title:
                        .headline
                    default:
                        .subheadline
                }
            }

            /// Returns the padding for the button variant.
            var padding: EdgeInsets {
                switch self {
                    case .regular,
                         .title:
                        .init(horizontal: 6)
                    case .primary,
                         .secondary,
                         .destructive:
                        .init(vertical: .spacingSmall, horizontal: .spacingMedium)
                }
            }

            /// Returns the foreground (text) color for the button variant based on the current theme.
            func foregroundColor(theme: Theme, isDestructive: Bool) -> Color {
                switch self {
                    case .regular,
                         .title:
                        isDestructive ? theme.legibleTextColor(theme.error) : theme.text1
                    case .primary:
                        theme.textOverPrimary
                    case .secondary:
                        isDestructive ? theme.error : theme.primary
                    case .destructive:
                        theme.textOverError
                }
            }

            /// Returns the background view for the button variant based on the current theme.
            @ViewBuilder func backgroundColor(theme: Theme, isDestructive: Bool) -> some View {
                switch self {
                    case .regular,
                         .title:
                        theme.transparent
                    case .primary:
                        Capsule()
                            .fill(theme.primary)
                    case .secondary:
                        Capsule()
                            .fill(theme.textOverPrimary)
                            .stroke(isDestructive ? theme.error : theme.primary, lineWidth: 1)
                    case .destructive:
                        Capsule()
                            .fill(theme.error)
                }
            }

            /// Indicates whether this variant shares its disabled state styling with the background.
            var sharedBackgroundDisabled: Bool {
                switch self {
                    case .primary,
                         .destructive,
                         .secondary:
                        true
                    default:
                        false
                }
            }

        }

        /// The visual variant to apply to the button. Defaults to `.regular`.
        var variant: Variant = .regular

        /// Creates a bar button style.
        ///
        /// - Parameter variant: The appearance. Defaults to ``Variant-swift.enum/regular``.
        public init(variant: Variant = .regular) {
            self.variant = variant
        }

        /// Styles the label with the variant's padding, font, color, and background, at half opacity while pressed
        /// or disabled.
        ///
        /// - Parameter configuration: The button's label, role, and pressed state.
        /// - Returns: The styled label.
        public func makeBody(configuration: Configuration) -> some View {
            let isDestructive = configuration.role == .destructive
            return configuration.label
                .modifier(BarButtonLabelModifier(
                    variant: isDestructive && variant == .primary ? .destructive : variant,
                    isDestructive: isDestructive,
                    isPressed: configuration.isPressed
                ))
                .modifier(ButtonHighlightModifier(shape: .capsule))
        }
    }

    /// Applies the bar button appearance to a label that isn't wrapped in a `Button`.
    struct BarButtonLabelModifier: ViewModifier {
        @Environment(\.theme) private var theme
        @Environment(\.isEnabled) private var enabled

        let variant: BarButtonStyle.Variant
        /// Whether the button has the destructive role. The filled variants have their own colors instead.
        var isDestructive = false
        var isPressed = false

        func body(content: Content) -> some View {
            content
                .padding(variant.padding)
                .font(variant.font)
                .foregroundStyle(variant.foregroundColor(theme: theme, isDestructive: isDestructive))
                .background(variant.backgroundColor(theme: theme, isDestructive: isDestructive))
                .contentShape(.rect)
                .opacity(isPressed || !enabled ? 0.5 : 1)
        }
    }

#endif
