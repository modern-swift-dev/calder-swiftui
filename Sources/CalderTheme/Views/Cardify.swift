#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import Foundation
    import SwiftUI

    /// A view modifier that wraps any view in a styled “card”:
    /// places it on a thin or thick material, rounds its corners, and adds the theme's border and a subtle shadow.
    ///
    /// The background is always a material, so the theme's background colors don't affect it.
    ///
    /// `Cardify` provides a consistent visual presentation for content blocks,
    /// making them stand out and organizing information within the UI.
    public struct Cardify: ViewModifier {

        @Environment(\.theme) var theme
        /// The padding inside the card's leading and trailing edges, in points.
        public var horizontalPadding: CGFloat
        /// The padding inside the card's top and bottom edges, in points.
        public var verticalPadding: CGFloat
        /// The corner radius of the card, in points.
        public var radius: CGFloat
        /// Whether the card uses the thick material instead of the thin one.
        public var thick: Bool

        /// Initializes a new instance of `Cardify`.
        public init(
            horizontalPadding: CGFloat = .spacingMedium,
            verticalPadding: CGFloat = .spacingMedium,
            radius: CGFloat = .spacingSmall,
            thick: Bool = false
        ) {
            self.horizontalPadding = horizontalPadding
            self.verticalPadding = verticalPadding
            self.radius = radius
            self.thick = thick
        }

        /// The content and behavior of the `Cardify` modifier.
        /// - Parameter content: The content view to which the modifier is applied.
        /// - Returns: A view that wraps the content in a card-like style.
        public func body(content: Content) -> some View {
            content
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, verticalPadding)
                .background(thick ? Material.thick : Material.thin)
                .contentShape(RoundedRectangle(cornerRadius: radius))
                .clipShape(RoundedRectangle(cornerRadius: radius))
                .overlay {
                    RoundedRectangle(cornerRadius: radius)
                        .stroke(theme.border, lineWidth: 1)
                        .shadow(color: theme.shadow, radius: 4, x: 2, y: 2)
                }
        }
    }

    /// Applies a card-like style around the view:
    /// uses `Cardify` to add a material background, rounded corners, a border, and a shadow.
    public extension View {
        /// Applies a card-like style to the view.
        ///
        /// This modifier wraps the view in a styled "card," adding a material
        /// background, rounded corners, a border, and a subtle shadow, as defined by `Cardify`.
        /// - Returns: A view with the card-like style applied.
        func cardify(
            horizontalPadding: CGFloat = .spacingMedium,
            verticalPadding: CGFloat = .spacingMedium,
            radius: CGFloat = .spacingSmall,
            thick: Bool = false
        ) -> some View {
            modifier(
                Cardify(
                    horizontalPadding: horizontalPadding,
                    verticalPadding: verticalPadding,
                    radius: radius,
                    thick: thick
                )
            )
        }

        /// Wraps the view in a card with the same padding on all sides. See ``Cardify``.
        ///
        /// - Parameters:
        ///   - padding: The padding inside every edge, in points.
        ///   - radius: The corner radius, in points. Defaults to 12.
        ///   - thick: Whether to use the thick material instead of the thin one. Defaults to `false`.
        /// - Returns: The view as a card.
        func cardify(
            padding: CGFloat,
            radius: CGFloat = .spacingSmall,
            thick: Bool = false
        ) -> some View {
            modifier(
                Cardify(
                    horizontalPadding: padding,
                    verticalPadding: padding,
                    radius: radius,
                    thick: thick
                )
            )
        }
    }

#endif

#if canImport(SwiftUI)
    import CalderUIKit
    import SwiftUI

    #if DEBUG
        import SnapshotPreviews

        @MainActor enum CardifyPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device

            static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("default") {
                    VStack(alignment: .leading, spacing: .xxs) {
                        Text("Card Title")
                            .font(.headline)
                        Text("This is a sample card.")
                            .font(.subheadline)
                    }
                    .padding(.spacingMedium)
                    .cardify()
                }

                PreviewSnapshot("custom") {
                    Text("Custom card")
                        .cardify(horizontalPadding: .spacingLarge, verticalPadding: .xxs, radius: .spacingLarge, thick: true)
                }
            }
        }
    #endif
#endif
