#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import Foundation
    import SwiftUI

    /// A capsule‐shaped label showing status text with customizable background and foreground styles.
    public struct StatusPill: View {

        /// Predefined color variants or custom colors for the pill.
        public enum Variant {
            /// A custom variant allowing specification of distinct background and foreground styles.
            /// - Parameters:
            ///   - background: The custom background shape style for the pill.
            ///   - foreground: The custom foreground shape style for the text.
            case custom(background: any ShapeStyle, foreground: any ShapeStyle)
            /// An informational variant, typically used for neutral statuses.
            case info

            /// A success variant, typically used for positive outcomes.
            case success

            /// A warning variant, typically used for cautionary messages.
            case warn

            /// An error variant, typically used for critical issues.
            case error

            /// Provides the appropriate background color style for the given variant based on the theme.
            /// - Parameter theme: The current theme environment.
            /// - Returns: An `AnyShapeStyle` representing the background color.
            func backgroundColor(for theme: Theme) -> AnyShapeStyle {
                let style: any ShapeStyle = switch self {
                    case let .custom(background, _):
                        background
                    case .info:
                        LinearGradient(darken: theme.primary)
                    case .success:
                        LinearGradient(darken: theme.success)
                    case .warn:
                        LinearGradient(darken: theme.warning)
                    case .error:
                        LinearGradient(darken: theme.error)
                }
                return AnyShapeStyle(style)
            }

            /// Provides the appropriate foreground color style for the given variant based on the theme.
            /// - Parameter theme: The current theme environment.
            /// - Returns: An `AnyShapeStyle` representing the foreground color.
            func foregroundColor(for theme: Theme) -> AnyShapeStyle {
                if let token = foregroundToken(for: theme) {
                    return AnyShapeStyle(token)
                }
                if case let .custom(_, foreground) = self {
                    return AnyShapeStyle(foreground)
                }
                return AnyShapeStyle(theme.textOverPrimary)
            }

            /// Provides the theme text colour drawn over the variant's background.
            /// - Parameter theme: The current theme environment.
            /// - Returns: The theme colour token, or `nil` for a custom variant.
            func foregroundToken(for theme: Theme) -> Color? {
                switch self {
                    case .custom:
                        nil
                    case .info:
                        theme.textOverPrimary
                    case .success:
                        theme.textOverSuccess
                    case .warn:
                        theme.textOverWarning
                    case .error:
                        theme.textOverError
                }
            }
        }

        @Environment(\.theme) var theme
        private let label: LocalizableText

        /// The label text displayed within the pill.
        ///
        /// Text created from a `LocalizedStringResource` is resolved for the current locale.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``textResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use textResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var text: String {
            label.resolved
        }

        /// The text as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A text created
        /// from a `String` resolves to that string unchanged in every locale.
        public var textResource: LocalizedStringResource {
            label.resource
        }

        /// The style variant of the pill.
        public let variant: Variant

        /// Creates a custom-status pill with specified background and foreground colors.
        /// - Parameters:
        ///   - text: The label text displayed unchanged within the pill.
        ///   - background: Custom background color.
        ///   - foreground: Custom foreground color for the text.
        public init(text: String, background: Color, foreground: Color) {
            self.init(label: .verbatim(text), variant: .custom(background: background, foreground: foreground))
        }

        /// Creates a custom-status pill with localized text and specified background and foreground colors.
        ///
        /// SwiftUI looks up the resource in its bundle and table using the environment's locale.
        /// - Parameters:
        ///   - text: The localized label displayed within the pill.
        ///   - background: Custom background color.
        ///   - foreground: Custom foreground color for the text.
        public init(text: LocalizedStringResource, background: Color, foreground: Color) {
            self.init(label: .localized(text), variant: .custom(background: background, foreground: foreground))
        }

        /// Creates a status pill with a predefined variant.
        /// - Parameters:
        ///   - text: The label text displayed unchanged within the pill.
        ///   - variant: The predefined style variant.
        public init(text: String, variant: Variant) {
            self.init(label: .verbatim(text), variant: variant)
        }

        /// Creates a status pill with localized text and a predefined variant.
        ///
        /// SwiftUI looks up the resource in its bundle and table using the environment's locale.
        /// - Parameters:
        ///   - text: The localized label displayed within the pill.
        ///   - variant: The predefined style variant.
        public init(text: LocalizedStringResource, variant: Variant) {
            self.init(label: .localized(text), variant: variant)
        }

        private init(label: LocalizableText, variant: Variant) {
            self.label = label
            self.variant = variant
        }

        /// The label on a capsule. The corners stop growing when the label wraps, so they stay clear of its text.
        public var body: some View {
            let shape = RoundedRectangle(cornerRadius: .spacingLarge)

            label.text
                .padding(EdgeInsets(vertical: .xxs, horizontal: .spacingSmall))
                .font(.caption)
                .foregroundStyle(variant.foregroundColor(for: theme))
                .background(variant.backgroundColor(for: theme))
                .contentShape(shape)
                .clipShape(shape)
        }
    }

#endif

#if canImport(SwiftUI)
    import SwiftUI

    #if DEBUG
        import SnapshotPreviews

        @MainActor enum StatusPillPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device

            static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("default") {
                    PreviewContent()
                }
            }

            private struct PreviewContent: View {
                @Environment(\.theme) private var theme

                var body: some View {
                    VStack {
                        StatusPill(text: "Status", background: theme.error, foreground: theme.textOverInfo)
                        StatusPill(text: "Status", variant: .info)
                        StatusPill(text: "Status", variant: .success)
                        StatusPill(text: "Status", variant: .warn)
                        StatusPill(text: "Status", variant: .error)
                    }
                    .padding()
                }
            }
        }
    #endif
#endif
