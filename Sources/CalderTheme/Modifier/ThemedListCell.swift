#if canImport(SwiftUI)
    import CalderUIKit
    import Foundation
    import SwiftUI

    /// Styles a list row for Calder's themed lists: a clear row background, no row separator where the platform
    /// supports hiding it, and 12-point leading and trailing insets.
    ///
    /// Apply it with ``SwiftUICore/View/applyThemedCell(spacing:)``. ``FormField`` and ``FormFieldResponsive``
    /// already use it.
    public struct ThemedListCell: ViewModifier {

        @Environment(\.theme) var theme

        let spacing: CGFloat

        /// Creates the modifier.
        ///
        /// - Parameter spacing: The top and bottom row insets, in points, so adjacent rows are twice this far apart.
        ///   Defaults to 4.
        public init(spacing: CGFloat = .xxs) {
            self.spacing = spacing
        }

        /// Applies the row background, separator, and insets to a view.
        ///
        /// - Parameter content: The list row to style.
        /// - Returns: The styled row.
        public func body(content: Content) -> some View {
            content
                .listRowBackground(theme.transparent)
            #if !os(tvOS) && !os(watchOS)
                .listRowSeparator(.hidden)
            #endif
                .listRowInsets(
                    .init(
                        top: spacing,
                        leading: .spacingSmall,
                        bottom: spacing,
                        trailing: .spacingSmall
                    )
                )
        }
    }

    public extension View {

        /// Styles this list row with ``ThemedListCell``.
        ///
        /// - Parameter spacing: The top and bottom row insets, in points. Defaults to 4.
        /// - Returns: The styled row.
        func applyThemedCell(spacing: CGFloat = .xxs) -> some View {
            modifier(ThemedListCell(spacing: spacing))
        }
    }

#endif
