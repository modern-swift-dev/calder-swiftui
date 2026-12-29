#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import SFSafeSymbols
    import SwiftUI
    #if os(macOS)
        import AppKit
    #elseif os(watchOS)
        import WatchKit
    #else
        import UIKit
    #endif

    /// A SwiftUI view for secure password input with a toggle to reveal/hide the text.
    ///
    /// This component provides a `SecureField` for password entry and a button to
    /// switch between obscured and plain text visibility. It also supports leading accessories
    /// and displays validation messages.
    ///
    /// To control the focus from the parent view, apply `focused(_:)` with a focus state of that view:
    ///
    /// ```swift
    /// @FocusState private var isFocused: Bool
    ///
    /// var body: some View {
    ///     InputPassword(text: $password, placeholder: "Password")
    ///         .focused($isFocused)
    ///         .onAppear { isFocused = true }
    /// }
    /// ```
    public struct InputPassword: View {

        #if os(macOS)
            /// The platform's type for the meaning of a text field's content.
            public typealias ContentType = NSTextContentType
        #elseif os(watchOS)
            /// The platform's type for the meaning of a text field's content.
            public typealias ContentType = WKTextContentType
        #else
            /// The platform's type for the meaning of a text field's content.
            public typealias ContentType = UITextContentType
        #endif

        /// The two fields the view switches between.
        private enum Field {
            case secured
            case revealed
        }

        /// The theme of the environment.
        @Environment(\.theme) private var theme

        /// The actual value of the password field, as a `String` binding.
        @Binding public var text: String

        private let placeholderText: LocalizableText

        /// The placeholder text to display when the input field is empty.
        ///
        /// A placeholder created from a `LocalizedStringResource` is resolved for the current locale.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``placeholderResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use placeholderResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var placeholder: String {
            placeholderText.resolved
        }

        /// The placeholder text as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A placeholder created
        /// from a `String` resolves to that string unchanged in every locale.
        public var placeholderResource: LocalizedStringResource {
            placeholderText.resource
        }

        /// An optional `Image` to display as a leading accessory in the text field.
        public let leftAccessory: Image?

        /// A boolean indicating if the current input is considered invalid.
        public var invalid: Bool

        private var invalidMessageText: LocalizableText?

        /// An optional message to display when the input is invalid.
        ///
        /// VoiceOver reads the message as the text field's hint. A message created from a
        /// `LocalizedStringResource` is resolved for the current locale. Assigning a string
        /// replaces it with a message displayed unchanged.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``invalidMessageResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use invalidMessageResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var invalidMessage: String? {
            get { invalidMessageText?.resolved }
            set { invalidMessageText = newValue.map(LocalizableText.verbatim) }
        }

        /// The message to display when the input is invalid, as a localized string resource, or `nil` for none.
        ///
        /// VoiceOver reads the message as the text field's hint. Set its `locale` to the locale you need and resolve it
        /// with `String(localized:)`. A message created from a `String` resolves to that string unchanged
        /// in every locale. Assigning a resource replaces the message.
        public var invalidMessageResource: LocalizedStringResource? {
            get { invalidMessageText?.resource }
            set { invalidMessageText = newValue.map(LocalizableText.localized) }
        }

        /// A boolean indicating whether to display a border around the text view.
        let displayTextViewBorder: Bool

        /// The state of the secure field, either secured (hidden) or unsecured (visible).
        @State public var isSecuredEntry: Bool

        /// A focus state that isn't connected to the text field.
        ///
        /// - Note: Deprecated because setting it on the view a parent creates never moved the focus. Apply
        ///   `focused(_:)` to the input, with a `@FocusState` property of the parent view.
        @available(*, deprecated, message: "Has no effect. Apply the focused(_:) modifier to the input, with a @FocusState property of the parent view.")
        @FocusState public var focused: Bool

        /// The field with focus, used to move the focus to the other field when it replaces this one.
        @FocusState private var focusedField: Field?

        /// The content type of the field.
        private let contentType: ContentType

        /// The horizontal size class of the environment.
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass

        /// Initializes an `InputPassword` view.
        ///
        /// The field hides its text by default. Pass `false` for `isSecuredEntry` to start with the
        /// text revealed. Users can toggle visibility with the reveal button either way.
        /// - Parameters:
        ///   - text: A binding to the `String` value of the password.
        ///   - placeholder: The placeholder text. Defaults to an empty string.
        ///   - leftAccessory: An optional leading image. Defaults to `nil`.
        ///   - invalid: A boolean indicating if the input is invalid. Defaults to `false`. An invalid input draws
        ///     an error border even when `displayTextViewBorder` is `false`.
        ///   - invalidMessage: An optional error message, displayed and read by VoiceOver as the field's hint only while `invalid` is `true`. Defaults to `nil`.
        ///   - isSecuredEntry: Whether the field initially hides its text. Defaults to `true`.
        ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text field. Defaults to `true`.
        ///   - contentType: The content type the system uses to suggest passwords, whether or not the text is visible.
        ///     Pass `.newPassword` where people choose a password. Defaults to `.password`. Don't set it with
        ///     `textContentType(_:)`, which doesn't apply while the text is visible.
        public init(
            text: Binding<String>,
            placeholder: String = "",
            leftAccessory: Image? = nil,
            invalid: Bool = false,
            invalidMessage: String? = nil,
            isSecuredEntry: Bool = true,
            displayTextViewBorder: Bool = true,
            contentType: ContentType = .password
        ) {
            self.init(
                text: text,
                placeholderText: .verbatim(placeholder),
                leftAccessory: leftAccessory,
                invalid: invalid,
                invalidMessageText: invalidMessage.map(LocalizableText.verbatim),
                isSecuredEntry: isSecuredEntry,
                displayTextViewBorder: displayTextViewBorder,
                contentType: contentType
            )
        }

        /// Initializes an `InputPassword` view with a localized placeholder and invalid message.
        ///
        /// SwiftUI looks up each resource in its bundle and table using the environment's locale.
        /// The field hides its text by default. Pass `false` for `isSecuredEntry` to start with the
        /// text revealed. Users can toggle visibility with the reveal button either way.
        /// - Parameters:
        ///   - text: A binding to the `String` value of the password.
        ///   - placeholder: The localized placeholder text.
        ///   - leftAccessory: An optional leading image. Defaults to `nil`.
        ///   - invalid: A boolean indicating if the input is invalid. Defaults to `false`. An invalid input draws
        ///     an error border even when `displayTextViewBorder` is `false`.
        ///   - invalidMessage: An optional localized error message, displayed and read by VoiceOver as the field's hint only while `invalid` is `true`. Defaults to `nil`.
        ///   - isSecuredEntry: Whether the field initially hides its text. Defaults to `true`.
        ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text field. Defaults to `true`.
        ///   - contentType: The content type the system uses to suggest passwords, whether or not the text is visible.
        ///     Pass `.newPassword` where people choose a password. Defaults to `.password`. Don't set it with
        ///     `textContentType(_:)`, which doesn't apply while the text is visible.
        public init(
            text: Binding<String>,
            placeholder: LocalizedStringResource,
            leftAccessory: Image? = nil,
            invalid: Bool = false,
            invalidMessage: LocalizedStringResource? = nil,
            isSecuredEntry: Bool = true,
            displayTextViewBorder: Bool = true,
            contentType: ContentType = .password
        ) {
            self.init(
                text: text,
                placeholderText: .localized(placeholder),
                leftAccessory: leftAccessory,
                invalid: invalid,
                invalidMessageText: invalidMessage.map(LocalizableText.localized),
                isSecuredEntry: isSecuredEntry,
                displayTextViewBorder: displayTextViewBorder,
                contentType: contentType
            )
        }

        private init(
            text: Binding<String>,
            placeholderText: LocalizableText,
            leftAccessory: Image?,
            invalid: Bool,
            invalidMessageText: LocalizableText?,
            isSecuredEntry: Bool,
            displayTextViewBorder: Bool,
            contentType: ContentType
        ) {
            _text = text
            self.placeholderText = placeholderText
            self.leftAccessory = leftAccessory
            self.invalid = invalid
            self.invalidMessageText = invalidMessageText
            self.displayTextViewBorder = displayTextViewBorder
            self.contentType = contentType
            _isSecuredEntry = .init(initialValue: isSecuredEntry)
        }

        /// The content and behavior of the view.
        public var body: some View {
            VStack(alignment: .leading, spacing: .xxs) {
                HStack(spacing: .spacingSmall) {
                    if let leftAccessory {
                        leftAccessory
                            .renderingMode(.template).scaledToFit()
                            .imageScale(.medium)
                            .frame(width: 24, height: 24)
                            .foregroundColor(iconColor)
                            .accessibilityHidden(true)
                    }

                    Group {
                        if isSecuredEntry {
                            securedField
                                .focused($focusedField, equals: .secured)
                        } else {
                            // Keep revealed passwords out of autocorrection and the keyboard's learned words.
                            TextField(text: $text) {
                                placeholderText.text
                            }
                            .textContentType(contentType)
                            .autocorrectionDisabled()
                            #if !os(macOS)
                                .textInputAutocapitalization(.never)
                            #endif
                                .focused($focusedField, equals: .revealed)
                        }
                    }
                    .font(.body)
                    .foregroundStyle(fgColor)
                    .textFieldStyle(.plain)
                    .accessibilityHint(displayedMessage?.text ?? Text(verbatim: ""))

                    Button(action: {
                        let isEditing = focusedField != nil
                        isSecuredEntry.toggle()
                        if isEditing {
                            focusedField = isSecuredEntry ? .secured : .revealed
                        }
                    }, label: {
                        Image(systemSymbol: isSecuredEntry ? .eye : .eyeSlash)
                            .renderingMode(.template).scaledToFit()
                            .imageScale(.medium)
                            .frame(width: 24, height: 24)
                            .foregroundColor(iconColor)
                    })
                    // With the automatic style, a list makes the button the action of its whole row, and macOS draws a bezel.
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text(revealButtonAccessibilityLabel))
                }
                .padding(.vertical, .spacingSmall)
                .padding(.horizontal, .xs)
                .background(Material.regular)
                .clipShape(RoundedRectangle(cornerRadius: .xxs))
                .contentShape(RoundedRectangle(cornerRadius: .xxs))
                .overlay(
                    RoundedRectangle(cornerRadius: .xxs)
                        .stroke(
                            borderColor,
                            lineWidth: borderLineWidth
                        )
                )

                if let displayedMessage {
                    HStack(spacing: .spacingSmall) {
                        Spacer()

                        displayedMessage.text
                            .font(.caption)
                            .foregroundStyle(fgColor)
                            .lineLimit(3)
                            .padding(.horizontal, .xxs)
                            // VoiceOver reads the message as the field's hint.
                            .accessibilityHidden(true)
                    }
                }
            }
        }

        @ViewBuilder private var securedField: some View {
            let field = SecureField(text: $text) {
                placeholderText.text
            }
            if contentType == .password {
                // The system treats secure fields as passwords, and a caller's `textContentType(_:)` still applies.
                field
            } else {
                field.textContentType(contentType)
            }
        }

        /// The VoiceOver label of the reveal button, describing the action it performs.
        var revealButtonAccessibilityLabel: LocalizedStringResource {
            isSecuredEntry
                ? LocalizedStringResource("inputPassword.showPassword", bundle: .module)
                : LocalizedStringResource("inputPassword.hidePassword", bundle: .module)
        }

        /// The message to display and to read as the field's hint, or `nil` while the input is valid.
        private var displayedMessage: LocalizableText? {
            invalid ? invalidMessageText : nil
        }

        /// The border width, drawn whenever the border is displayed or the input is invalid.
        var borderLineWidth: CGFloat {
            displayTextViewBorder || invalid ? 2 : 0
        }

        /// The foreground color of the text input.
        private var fgColor: Color {
            theme.text1
        }

        /// The border color of the text input, changing based on focus and invalid state.
        private var iconColor: Color {
            if invalid {
                return theme.error
            }

            if focusedField != nil {
                return theme.primary
            }

            return theme.text2
        }

        /// The border color of the text input, changing based on focus and invalid state.
        private var borderColor: Color {
            if invalid {
                return theme.error
            }

            if focusedField != nil {
                return theme.primary
            }

            return displayTextViewBorder ? theme.text3 : theme.transparent
        }
    }

#endif

#if DEBUG
    #if canImport(SwiftUI)
        import SFSafeSymbols
        import SnapshotPreviews
        import SwiftUI

        @MainActor enum InputPasswordPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device

            @SnapshotBuilder static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("empty") {
                    InputPasswordPreviewHost(initialText: "", isSecuredEntry: true)
                }

                PreviewSnapshot("filled") {
                    InputPasswordPreviewHost(initialText: "test123~!", isSecuredEntry: true)
                }

                PreviewSnapshot("invalid") {
                    InputPasswordPreviewHost(
                        initialText: "test123~!",
                        invalid: true,
                        invalidMessage: "Invalid password!",
                        isSecuredEntry: false
                    )
                }

                PreviewSnapshot("unsecured") {
                    InputPasswordPreviewHost(initialText: "test123~!", isSecuredEntry: false)
                }
            }

            private struct InputPasswordPreviewHost: View {
                @Environment(\.theme) private var theme
                @State private var text: String

                private let invalid: Bool
                private let invalidMessage: String?
                private let isSecuredEntry: Bool

                init(
                    initialText: String,
                    invalid: Bool = false,
                    invalidMessage: String? = nil,
                    isSecuredEntry: Bool
                ) {
                    _text = State(initialValue: initialText)
                    self.invalid = invalid
                    self.invalidMessage = invalidMessage
                    self.isSecuredEntry = isSecuredEntry
                }

                var body: some View {
                    VStack {
                        InputPassword(
                            text: $text,
                            placeholder: "Password",
                            leftAccessory: Image(systemSymbol: .lock),
                            invalid: invalid,
                            invalidMessage: invalidMessage,
                            isSecuredEntry: isSecuredEntry
                        )
                        Spacer()
                    }
                    .padding()
                    .background(theme.backgroundGradient)
                }
            }
        }
    #endif
#endif
