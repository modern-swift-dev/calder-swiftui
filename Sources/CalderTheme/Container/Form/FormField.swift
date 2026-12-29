#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import SwiftUI

    /// A generic form field container that displays a name/label and hosts custom content.
    ///
    /// This view provides a consistent layout for form elements, including an optional
    /// mandatory indicator. The content keeps its identity, state, and focus when the text size changes.
    public struct FormField<Content: View>: View {
        /// The theme
        @Environment(\.theme) private var theme
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        private let nameText: LocalizableText

        /// The name or label of the form field.
        ///
        /// A name created from a `LocalizedStringResource` is resolved for the current locale.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``nameResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use nameResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var name: String {
            nameText.resolved
        }

        /// The name as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A name created
        /// from a `String` resolves to that string unchanged in every locale.
        public var nameResource: LocalizedStringResource {
            nameText.resource
        }

        /// A boolean indicating if the field is mandatory, displaying an asterisk if `true`.
        public let mandatory: Bool
        /// The custom content to be displayed within the form field, typically an input control.
        public let content: @MainActor @Sendable () -> Content

        /// Initializes a new `FormField` view.
        ///
        /// - Parameters:
        ///   - name: The label text for the form field, displayed unchanged.
        ///   - mandatory: A boolean value indicating if the field is required. Defaults to `false`.
        ///   - content: A `ViewBuilder` that provides the content (e.g., an `InputText`, `Toggle`)
        ///              to be displayed alongside the field name.
        public init(
            name: String,
            mandatory: Bool = false,
            @ViewBuilder content: @escaping @MainActor () -> Content
        ) {
            self.init(nameText: .verbatim(name), mandatory: mandatory, content: content)
        }

        /// Initializes a new `FormField` view with a localized name.
        ///
        /// SwiftUI looks up the name in its bundle and table using the environment's locale.
        ///
        /// - Parameters:
        ///   - name: The localized label for the form field.
        ///   - mandatory: A boolean value indicating if the field is required. Defaults to `false`.
        ///   - content: A `ViewBuilder` that provides the content (e.g., an `InputText`, `Toggle`)
        ///              to be displayed alongside the field name.
        public init(
            name: LocalizedStringResource,
            mandatory: Bool = false,
            @ViewBuilder content: @escaping @MainActor () -> Content
        ) {
            self.init(nameText: .localized(name), mandatory: mandatory, content: content)
        }

        /// Initializes a new `FormField` view from a name that's either verbatim or localized.
        init(
            nameText: LocalizableText,
            mandatory: Bool,
            @ViewBuilder content: @escaping @MainActor () -> Content
        ) {
            self.nameText = nameText
            self.mandatory = mandatory
            self.content = content
        }

        /// One row with the name at the leading edge and the content at the trailing edge, at least 52 points high,
        /// on a regular material with the themed list cell style. At accessibility text sizes the name is above the
        /// content.
        public var body: some View {
            let isStacked = dynamicTypeSize.isAccessibilitySize
            let layout = isStacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: .xxs))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 0))

            layout {
                HStack(alignment: .center, spacing: 0) {
                    nameText.text
                        .font(.headline)
                        .foregroundStyle(theme.text1)

                    if mandatory {
                        FormRequiredMarker(font: .subheadline)
                    }
                }

                if !isStacked {
                    Spacer()
                }

                content()
            }
            .frame(maxWidth: isStacked ? .infinity : nil, alignment: .leading)
            .padding(.spacingSmall)
            .frame(minHeight: 52)
            .background(Material.regular)
            .applyThemedCell()
        }
    }

#endif

#if DEBUG
    import SnapshotPreviews

    @MainActor enum FormFieldPreviews: PreviewProvider, SnapshotProvider {
        static let defaultLayout: PreviewSnapshotLayout = .device

        static var snapshots: [PreviewSnapshot] {
            PreviewSnapshot("Basic Field") { Content(mandatory: false) }
            PreviewSnapshot("Mandatory Field") { Content(mandatory: true) }
        }

        private struct Content: View {
            let mandatory: Bool

            var body: some View {
                NavigationStack {
                    List {
                        Section {
                            FormField(name: "Test", mandatory: mandatory) {
                                Text(verbatim: "Value")
                            }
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
