#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import SFSafeSymbols
    import SwiftUI

    /// A form field component that adapts its layout based on the horizontal size class.
    ///
    /// In a compact environment (e.g., iPhone portrait), the name and content are stacked vertically.
    /// In a regular environment (e.g., iPhone landscape, iPad), they are arranged horizontally.
    /// It can also include an optional accessory view, such as a chevron, which is decorative and hidden from
    /// VoiceOver.
    ///
    /// The content keeps its identity, state, and focus when the size class changes.
    public struct FormFieldResponsive<Content: View>: View {
        /// The theme
        @Environment(\.theme) private var theme
        private let nameText: LocalizableText

        /// The name or label for the form field.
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
        /// The custom content to be displayed within the form field. It receives the current
        /// `UserInterfaceSizeClass` for adaptive layout.
        public let content: @MainActor @Sendable (UserInterfaceSizeClass?) -> Content
        /// An optional accessory image (e.g., an SF Symbol) to display at the end of the field.
        ///
        /// The image isn't mirrored in right-to-left layouts, so use a directional symbol such as `chevron.forward`
        /// for an image that should follow the layout direction.
        public let accessory: Image?

        @Environment(\.horizontalSizeClass) var horizontalSizeClass

        /// Initializes a new `FormFieldResponsive` view.
        ///
        /// - Parameters:
        ///   - name: The label text for the form field, displayed unchanged.
        ///   - mandatory: A boolean value indicating if the field is required. Defaults to `false`.
        ///   - accessory: An optional `Image` to display as an accessory. Defaults to `nil`. It isn't mirrored in
        ///                right-to-left layouts: pass a directional symbol, such as `chevron.forward`, when it
        ///                should be.
        ///   - content: A `ViewBuilder` that provides the content (e.g., a `Text` view, an `InputText`)
        ///              to be displayed alongside the field name. The `UserInterfaceSizeClass`
        ///              is passed to the content closure for adaptive layout.
        public init(
            name: String,
            mandatory: Bool = false,
            accessory: Image? = nil,
            @ViewBuilder content: @escaping @MainActor (UserInterfaceSizeClass?) -> Content
        ) {
            self.init(nameText: .verbatim(name), mandatory: mandatory, accessory: accessory, content: content)
        }

        /// Initializes a new `FormFieldResponsive` view with a localized name.
        ///
        /// SwiftUI looks up the name in its bundle and table using the environment's locale.
        ///
        /// - Parameters:
        ///   - name: The localized label for the form field.
        ///   - mandatory: A boolean value indicating if the field is required. Defaults to `false`.
        ///   - accessory: An optional `Image` to display as an accessory. Defaults to `nil`. It isn't mirrored in
        ///                right-to-left layouts: pass a directional symbol, such as `chevron.forward`, when it
        ///                should be.
        ///   - content: A `ViewBuilder` that provides the content (e.g., a `Text` view, an `InputText`)
        ///              to be displayed alongside the field name. The `UserInterfaceSizeClass`
        ///              is passed to the content closure for adaptive layout.
        public init(
            name: LocalizedStringResource,
            mandatory: Bool = false,
            accessory: Image? = nil,
            @ViewBuilder content: @escaping @MainActor (UserInterfaceSizeClass?) -> Content
        ) {
            self.init(nameText: .localized(name), mandatory: mandatory, accessory: accessory, content: content)
        }

        init(
            nameText: LocalizableText,
            mandatory: Bool,
            accessory: Image?,
            @ViewBuilder content: @escaping @MainActor (UserInterfaceSizeClass?) -> Content
        ) {
            self.nameText = nameText
            self.mandatory = mandatory
            self.content = content
            self.accessory = accessory
        }

        /// The row. A compact horizontal size class stacks the name above the content and keeps the accessory at
        /// the trailing edge. Otherwise the name, content, and accessory share one line.
        ///
        /// The row is at least 52 points high, on a regular material with the themed list cell style.
        public var body: some View {
            let isCompact = horizontalSizeClass == .compact
            let layout = isCompact
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: .xxs))
                : AnyLayout(HStackLayout(alignment: .center, spacing: .xxs))

            HStack(alignment: .center, spacing: .xxs) {
                layout {
                    createFieldName()
                    if !isCompact {
                        Spacer()
                    }
                    content(horizontalSizeClass)
                }

                if isCompact {
                    Spacer()
                }
                createAccessory()
            }
            .padding(.spacingSmall)
            .frame(minHeight: 52)
            .background(Material.regular)
            .applyThemedCell()
        }

        @ViewBuilder private func createAccessory() -> some View {
            if let accessory {
                accessory
                    .symbolRenderingMode(.monochrome)
                    .renderingMode(.template)
                    .imageScale(.small)
                    .foregroundStyle(theme.text2)
                    .accessibilityHidden(true)
            }
        }

        private func createFieldName() -> some View {
            HStack(alignment: .center, spacing: 0) {
                nameText.text
                    .font(.headline)
                    .foregroundStyle(theme.text1)

                if mandatory {
                    FormRequiredMarker(font: .headline)
                }
            }
        }
    }

    public extension FormFieldResponsive where Content == EmptyView {
        /// Initializes a new `FormFieldResponsive` view with an `EmptyView` as content.
        /// This initializer is useful for creating simple navigation links or fields
        /// where the content is implicitly handled by the navigation action.
        ///
        /// - Parameters:
        ///   - name: The label text for the form field, displayed unchanged.
        ///   - mandatory: A boolean value indicating if the field is required. Defaults to `false`.
        ///   - accessory: An `Image` to display as an accessory. Defaults to a chevron that points to the trailing
        ///                edge. Another image isn't mirrored in right-to-left layouts: pass a directional symbol,
        ///                such as `chevron.forward`, when it should be.
        init(
            name: String,
            mandatory: Bool = false,
            accessory: Image = Image(systemSymbol: .chevronForward)
        ) {
            self.init(nameText: .verbatim(name), mandatory: mandatory, accessory: accessory) { _ in EmptyView() }
        }

        /// Initializes a new `FormFieldResponsive` view with a localized name and an `EmptyView` as content.
        ///
        /// SwiftUI looks up the name in its bundle and table using the environment's locale.
        ///
        /// - Parameters:
        ///   - name: The localized label for the form field.
        ///   - mandatory: A boolean value indicating if the field is required. Defaults to `false`.
        ///   - accessory: An `Image` to display as an accessory. Defaults to a chevron that points to the trailing
        ///                edge. Another image isn't mirrored in right-to-left layouts: pass a directional symbol,
        ///                such as `chevron.forward`, when it should be.
        init(
            name: LocalizedStringResource,
            mandatory: Bool = false,
            accessory: Image = Image(systemSymbol: .chevronForward)
        ) {
            self.init(nameText: .localized(name), mandatory: mandatory, accessory: accessory) { _ in EmptyView() }
        }
    }

#endif

#if DEBUG
    import SnapshotPreviews

    @MainActor enum FormFieldResponsivePreviews: PreviewProvider, SnapshotProvider {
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
                            FormFieldResponsive(
                                name: "Test",
                                mandatory: mandatory,
                                accessory: Image(systemSymbol: .chevronForward)
                            ) { _ in
                                Text(verbatim: mandatory ? "Value2" : "Value1")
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
