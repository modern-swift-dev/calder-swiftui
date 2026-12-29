#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import SFSafeSymbols
    import SwiftUI

    /// A styled button designed for use within forms, adhering to the application's theme.
    ///
    /// This button provides a consistent look and feel for actions within a form,
    /// with an option for a destructive visual style.
    public struct FormButton: View {

        /// The theme
        @Environment(\.theme) private var theme
        private let label: LocalizableText

        /// The text displayed on the button.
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

        /// A boolean indicating if the button has a destructive action,
        /// which alters its visual style to indicate a potentially unrecoverable operation.
        public let destructive: Bool
        /// The action to perform when the button is tapped.
        public let action: @Sendable @MainActor () -> Void

        /// The horizontal size class
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass

        /// Initializes a new `FormButton`.
        ///
        /// - Parameters:
        ///   - text: The text to display unchanged on the button.
        ///   - destructive: A boolean value indicating if the button's action is destructive.
        ///                  Defaults to `false`.
        ///   - action: The closure to execute when the button is tapped.
        public init(text: String, destructive: Bool = false, action: @escaping @Sendable @MainActor () -> Void) {
            label = .verbatim(text)
            self.destructive = destructive
            self.action = action
        }

        /// Initializes a new `FormButton` with localized text.
        ///
        /// SwiftUI looks up the text in its bundle and table using the environment's locale.
        ///
        /// - Parameters:
        ///   - text: The localized text to display on the button.
        ///   - destructive: A boolean value indicating if the button's action is destructive.
        ///                  Defaults to `false`.
        ///   - action: The closure to execute when the button is tapped.
        public init(text: LocalizedStringResource, destructive: Bool = false, action: @escaping @Sendable @MainActor () -> Void) {
            label = .localized(text)
            self.destructive = destructive
            self.action = action
        }

        /// The button, stretched to the row's width with its text centred, in the tertiary themed style.
        ///
        /// On platforms other than macOS and watchOS it also removes the list row insets.
        public var body: some View {
            Button(action: {
                action()
            }, label: {
                HStack(alignment: .center, spacing: 0) {
                    Spacer()
                    label.text
                        .multilineTextAlignment(.center)
                    Spacer()
                }
                .padding(.vertical, .spacingMedium)
            })
            .applyThemedStyle(variant: .tertiary(destructive: destructive, custom: nil))
            #if os(tvOS)
                // The row clips its content, so leave room for the sides of the focus ring.
                .padding(.horizontal, .spacingSmall)
            #endif
            #if !os(macOS) && !os(watchOS)
            .listRowInsets(EdgeInsets())
                #if !os(tvOS)
                    .listRowSpacing(0)
                #endif
            #endif
        }
    }

#endif

#if DEBUG
    import SnapshotPreviews

    @MainActor enum FormButtonPreviews: PreviewProvider, SnapshotProvider {
        static let defaultLayout: PreviewSnapshotLayout = .device

        static var snapshots: [PreviewSnapshot] {
            PreviewSnapshot("Normal Button") { Content(destructive: false) }
            PreviewSnapshot("Destructive Button") { Content(destructive: true) }
        }

        private struct Content: View {
            let destructive: Bool

            var body: some View {
                NavigationStack {
                    List {
                        Section {
                            FormButton(
                                text: destructive ? "Reset Filters" : "Apply Filters",
                                destructive: destructive,
                                action: {}
                            )
                        }
                    }
                    #if !os(macOS) && !os(watchOS)
                    .listStyle(.grouped)
                        #if !os(tvOS)
                            .navigationBarTitleDisplayMode(.inline)
                        #endif
                    #endif
                }
            }
        }
    }
#endif
