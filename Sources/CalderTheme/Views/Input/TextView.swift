#if canImport(SwiftUI)
    #if !os(watchOS) && !os(tvOS)
        import CalderStdLib
        import CalderUIKit
        import Foundation
        import SwiftUI

        /// A SwiftUI view for a multi-line text input area, similar to `UITextView`.
        ///
        /// This view provides features such as placeholder text, character limit, and visual feedback for invalid input.
        /// Text longer than `maxLength` is cut when the view appears and when the limit is lowered. While editing, only the text being
        /// inserted is shortened, so the rest of the text and the caret stay in place. Text that is being composed, for example in
        /// Chinese, Japanese, or Korean, can exceed the limit until it's committed. A negative `maxLength` counts as 0.
        public struct TextView: View {

            @Environment(\.theme) var theme

            /// A binding to the `String` value of the text area.
            @Binding public var text: String

            /// Focus state for the text area, allowing programmatic control of focus.
            @FocusState var isFocused

            /// The selection of the editor, used to cut text at the caret and to keep the caret in place.
            @State private var selection: TextSelection?
            /// Whether text is being composed in the editor. It isn't cut until it's committed.
            @State private var isComposing = false

            /// A boolean indicating if the current input is considered invalid.
            let invalid: Bool
            /// An optional message to display when the input is invalid.
            let invalidMessage: LocalizableText?
            /// The placeholder text displayed when the text area is empty.
            let placeholder: LocalizableText?
            /// The locale used to format the character counter.
            @Environment(\.locale) private var locale
            /// A boolean indicating whether to display a border around the text area.
            let displayTextViewBorder: Bool
            /// The maximum length of text allowed in the text area. A negative value is stored as 0.
            let maxLength: Int?
            /// The fixed height of the text area.
            let height: CGFloat?

            /// Initializes a `TextView` view.
            /// - Parameters:
            ///   - text: A binding to the `String` value of the text area.
            ///   - invalid: A boolean indicating if the input is invalid. Defaults to `false`. An invalid input draws
            ///     an error border even when `displayTextViewBorder` is `false`.
            ///   - invalidMessage: An optional error message, displayed and read by VoiceOver as the hint only while `invalid` is `true`. Defaults to `nil`.
            ///   - placeholder: The placeholder text. Defaults to `nil`.
            ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text area. Defaults to `true`.
            ///   - maxLength: The maximum length of text allowed; a negative value counts as 0. Defaults to `nil`.
            ///   - height: The fixed height of the text area. Defaults to `nil`.
            public init(
                text: Binding<String>,
                invalid: Bool = false,
                invalidMessage: String? = nil,
                placeholder: String? = nil,
                displayTextViewBorder: Bool = true,
                maxLength: Int? = nil,
                height: CGFloat? = nil
            ) {
                self.init(
                    text: text,
                    invalid: invalid,
                    invalidMessage: invalidMessage.map(LocalizableText.verbatim),
                    placeholder: placeholder.map(LocalizableText.verbatim),
                    displayTextViewBorder: displayTextViewBorder,
                    maxLength: maxLength,
                    height: height
                )
            }

            /// Initializes a `TextView` view with a localized placeholder and invalid message.
            ///
            /// SwiftUI looks up each resource in its bundle and table using the environment's locale.
            /// - Parameters:
            ///   - text: A binding to the `String` value of the text area.
            ///   - invalid: A boolean indicating if the input is invalid. Defaults to `false`. An invalid input draws
            ///     an error border even when `displayTextViewBorder` is `false`.
            ///   - invalidMessage: An optional localized error message, displayed and read by VoiceOver as the hint only while `invalid` is `true`. Defaults to `nil`.
            ///   - placeholder: The localized placeholder text.
            ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text area. Defaults to `true`.
            ///   - maxLength: The maximum length of text allowed; a negative value counts as 0. Defaults to `nil`.
            ///   - height: The fixed height of the text area. Defaults to `nil`.
            public init(
                text: Binding<String>,
                invalid: Bool = false,
                invalidMessage: LocalizedStringResource? = nil,
                placeholder: LocalizedStringResource,
                displayTextViewBorder: Bool = true,
                maxLength: Int? = nil,
                height: CGFloat? = nil
            ) {
                self.init(
                    text: text,
                    invalid: invalid,
                    invalidMessage: invalidMessage.map(LocalizableText.localized),
                    placeholder: .localized(placeholder),
                    displayTextViewBorder: displayTextViewBorder,
                    maxLength: maxLength,
                    height: height
                )
            }

            private init(
                text: Binding<String>,
                invalid: Bool,
                invalidMessage: LocalizableText?,
                placeholder: LocalizableText?,
                displayTextViewBorder: Bool,
                maxLength: Int?,
                height: CGFloat?
            ) {
                _text = text
                self.invalid = invalid
                self.placeholder = placeholder
                self.maxLength = maxLength.map { Swift.max($0, 0) }
                self.height = height
                self.displayTextViewBorder = displayTextViewBorder
                self.invalidMessage = invalidMessage
            }

            /// The content and behavior of the view.
            public var body: some View {
                VStack(alignment: .leading, spacing: .xs) {
                    // this hstack is just to simulate the lineFragmentPadding that we would normally
                    // adapt with the UITextView. It is unfortunately not supported in SwiftUI
                    HStack(alignment: .center, spacing: 0) {
                        ZStack(alignment: .topLeading) {
                            TextEditor(text: $text, selection: $selection)
                                .font(.body)
                                .foregroundStyle(theme.text1)
                                .scrollContentBackground(.hidden)
                                .frame(height: height)
                                .focused($isFocused)
                                .accessibilityLabel(placeholder?.text ?? Text(verbatim: ""))
                                .accessibilityHint(displayedMessage?.text ?? Text(verbatim: ""))
                                .modifier(TextCompositionModifier(isFocused: isFocused, isComposing: $isComposing))
                                .onChange(of: text, initial: true) { previousText, _ in
                                    enforceMaxLength(previousText: previousText)
                                }
                                .onChange(of: isComposing) {
                                    enforceMaxLength(previousText: text)
                                }
                                .onChange(of: maxLength) {
                                    // Nothing was inserted, so cut the end wherever the caret is.
                                    enforceMaxLength(previousText: "")
                                }

                            if !isFocused, let placeholder, text.isEmpty {
                                placeholder.text
                                    .font(.body)
                                    .foregroundStyle(theme.textFieldPlaceholder)
                                    .offset(x: .xxs, y: .xs)
                                    // Touches start editing in the editor below.
                                    .allowsHitTesting(false)
                                    // VoiceOver reads the placeholder as the editor's label.
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .padding(.xxs)
                    .background(Material.thin)
                    .contentShape(RoundedRectangle(cornerRadius: .spacingSmall))
                    .clipShape(RoundedRectangle(cornerRadius: .spacingSmall))
                    .overlay(
                        RoundedRectangle(cornerRadius: .spacingSmall)
                            .stroke(
                                borderColor,
                                lineWidth: displayTextViewBorder || invalid ? 1 : 0
                            )
                            .shadow(color: theme.shadow, radius: 4, x: 2, y: 2)
                    )

                    if let displayedMessage {
                        HStack(spacing: .spacingSmall) {
                            Spacer()

                            displayedMessage.text
                                .font(.caption)
                                .foregroundStyle(theme.text1)
                                .lineLimit(3)
                                .padding(.horizontal, .xxs)
                                // VoiceOver reads the message as the editor's hint.
                                .accessibilityHidden(true)
                        }
                    }

                    if let maxLength {
                        HStack(spacing: 0) {
                            Spacer()

                            Text(Self.characterCount(text.count, maxLength: maxLength, locale: locale))
                                .font(.caption)
                                .foregroundStyle(theme.text2)
                        }
                    }
                }
            }

            /// Cuts text that exceeds the limit, unless it's being composed.
            /// - Parameter previousText: The text before the change, used to find what was inserted.
            private func enforceMaxLength(previousText: String) {
                var caret: String.Index?
                // On macOS, SwiftUI also reports the selection of other text views while this one isn't focused.
                if isFocused, case let .selection(range) = selection?.indices, range.upperBound <= text.endIndex {
                    caret = range.upperBound
                }
                guard let maxLength, !isComposing, let excess = text.excess(over: maxLength, previous: previousText, caret: caret) else {
                    return
                }
                var newText = text
                newText.removeSubrange(excess)
                if let caret {
                    let offset = min(caret, excess.lowerBound).utf16Offset(in: text)
                    selection = TextSelection(insertionPoint: String.Index(utf16Offset: offset, in: newText))
                }
                text = newText
            }

            /// The character counter shown below the text area, such as "12 / 100 characters".
            /// - Parameters:
            ///   - count: The number of characters entered.
            ///   - maxLength: The maximum number of characters allowed.
            ///   - locale: The locale used to format both numbers and to choose the language.
            /// - Returns: The counter, looked up in the package's string catalog.
            static func characterCount(_ count: Int, maxLength: Int, locale: Locale) -> LocalizedStringResource {
                let count = count.formatted(.number.locale(locale))
                let limit = maxLength.formatted(.number.locale(locale))
                // A catalog plural variation would follow the locale's plural rules even where the English text is
                // shown, such as "21 character" in Russian. English, French, and Spanish all use the singular for one.
                var resource = maxLength == 1
                    ? LocalizedStringResource("textView.characterCount.one \(count) \(limit)", bundle: .module)
                    : LocalizedStringResource("textView.characterCount \(count) \(limit)", bundle: .module)
                resource.locale = locale
                return resource
            }

            /// The message to display and to read as the editor's hint, or `nil` while the input is valid.
            private var displayedMessage: LocalizableText? {
                invalid ? invalidMessage : nil
            }

            /// The border color of the text area, changing based on focus and invalid state.
            private var borderColor: Color {
                if invalid {
                    return theme.error.opacity(0.5)
                }

                if isFocused {
                    return theme.primary.opacity(0.5)
                }

                return displayTextViewBorder ? theme.text3 : theme.transparent
            }

        }

    #endif

#endif

#if DEBUG
    #if canImport(SwiftUI)
        #if !os(watchOS) && !os(tvOS)
            import CalderStdLib
            import CalderUIKit
            import SnapshotPreviews
            import SwiftUI

            @MainActor enum TextViewPreviews: PreviewProvider, SnapshotProvider {
                static let defaultLayout: PreviewSnapshotLayout = .device

                @SnapshotBuilder static var snapshots: [PreviewSnapshot] {
                    PreviewSnapshot("empty") {
                        TextViewPreviewHost(initialText: "")
                    }

                    PreviewSnapshot("filled") {
                        TextViewPreviewHost(initialText: String.loremIpsum)
                    }

                    PreviewSnapshot("invalid") {
                        TextViewPreviewHost(
                            initialText: String.loremIpsum,
                            invalid: true,
                            invalidMessage: "Error Message!"
                        )
                    }

                    PreviewSnapshot("placeholder") {
                        TextViewPreviewHost(initialText: "", placeholder: "Placeholder")
                    }

                    PreviewSnapshot("fixed height with character counter") {
                        TextViewPreviewHost(
                            initialText: String.loremIpsum,
                            maxLength: 100,
                            height: 120
                        )
                    }
                }

                private struct TextViewPreviewHost: View {
                    @Environment(\.theme) private var theme
                    @State private var text: String

                    private let invalid: Bool
                    private let invalidMessage: String?
                    private let placeholder: String?
                    private let maxLength: Int?
                    private let height: CGFloat?

                    init(
                        initialText: String,
                        invalid: Bool = false,
                        invalidMessage: String? = nil,
                        placeholder: String? = nil,
                        maxLength: Int? = nil,
                        height: CGFloat? = nil
                    ) {
                        _text = State(initialValue: initialText)
                        self.invalid = invalid
                        self.invalidMessage = invalidMessage
                        self.placeholder = placeholder
                        self.maxLength = maxLength
                        self.height = height
                    }

                    var body: some View {
                        VStack {
                            TextView(
                                text: $text,
                                invalid: invalid,
                                invalidMessage: invalidMessage,
                                placeholder: placeholder,
                                maxLength: maxLength,
                                height: height
                            )
                            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: 300)
                            Spacer()
                        }
                        .padding()
                        .background(theme.backgroundGradient)
                    }
                }
            }
        #endif
    #endif
#endif
