#if canImport(SwiftUI)
    #if !os(watchOS) && !os(tvOS)
        import CalderStdLib
        import CalderUIKit
        import Foundation
        import SwiftUI

        /// A SwiftUI view for a multi-line text input area, similar to `UITextView`, that supports `AttributedString`.
        ///
        /// This view provides features such as placeholder text, character limit with a character counter, and visual feedback for invalid input.
        /// Text longer than `maxLength` is cut when the view appears and when the limit is lowered. While editing, only the text being
        /// inserted is shortened, so the rest of the text and the caret stay in place. Text that is being composed, for example in
        /// Chinese, Japanese, or Korean, can exceed the limit until it's committed. A negative `maxLength` counts as 0.
        @available(iOS 26, macOS 26, *) public struct AttributedTextView: View {

            @Environment(\.theme) var theme
            @Environment(\.locale) private var locale

            /// A binding to the `AttributedString` value of the text area.
            @Binding public var text: AttributedString

            /// Focus state for the text area, allowing programmatic control of focus.
            @FocusState var isFocused

            /// The selection of the editor, used to cut text at the caret and to keep the caret in place.
            @State private var selection = AttributedTextSelection()
            /// Whether text is being composed in the editor. It isn't cut until it's committed.
            @State private var isComposing = false

            /// A boolean indicating if the current input is considered invalid.
            let invalid: Bool
            /// An optional message to display when the input is invalid.
            let invalidMessage: LocalizableText?
            /// The placeholder text displayed when the text area is empty.
            let placeholder: LocalizableText?
            /// A boolean indicating whether to display a border around the text area.
            let displayTextViewBorder: Bool
            /// The maximum length of text allowed in the text area. A negative value is stored as 0.
            let maxLength: Int?

            /// Initializes an `AttributedTextView` view.
            /// - Parameters:
            ///   - text: A binding to the `AttributedString` value of the text area.
            ///   - invalid: A boolean indicating if the input is invalid. Defaults to `false`. An invalid input draws
            ///     an error border even when `displayTextViewBorder` is `false`.
            ///   - invalidMessage: An optional error message, displayed and read by VoiceOver as the hint only while `invalid` is `true`. Defaults to `nil`.
            ///   - placeholder: The placeholder text. Defaults to `nil`.
            ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text area. Defaults to `true`.
            ///   - maxLength: The maximum length of text allowed; a negative value counts as 0. Defaults to `nil`.
            public init(
                text: Binding<AttributedString>,
                invalid: Bool = false,
                invalidMessage: String? = nil,
                placeholder: String? = nil,
                displayTextViewBorder: Bool = true,
                maxLength: Int? = nil
            ) {
                self.init(
                    text: text,
                    invalid: invalid,
                    invalidMessage: invalidMessage.map(LocalizableText.verbatim),
                    placeholder: placeholder.map(LocalizableText.verbatim),
                    displayTextViewBorder: displayTextViewBorder,
                    maxLength: maxLength
                )
            }

            /// Initializes an `AttributedTextView` view with a localized placeholder and invalid message.
            ///
            /// SwiftUI looks up each resource in its bundle and table using the environment's locale.
            /// - Parameters:
            ///   - text: A binding to the `AttributedString` value of the text area.
            ///   - invalid: A boolean indicating if the input is invalid. Defaults to `false`. An invalid input draws
            ///     an error border even when `displayTextViewBorder` is `false`.
            ///   - invalidMessage: An optional localized error message, displayed and read by VoiceOver as the hint only while `invalid` is `true`. Defaults to `nil`.
            ///   - placeholder: The localized placeholder text.
            ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text area. Defaults to `true`.
            ///   - maxLength: The maximum length of text allowed; a negative value counts as 0. Defaults to `nil`.
            public init(
                text: Binding<AttributedString>,
                invalid: Bool = false,
                invalidMessage: LocalizedStringResource? = nil,
                placeholder: LocalizedStringResource,
                displayTextViewBorder: Bool = true,
                maxLength: Int? = nil
            ) {
                self.init(
                    text: text,
                    invalid: invalid,
                    invalidMessage: invalidMessage.map(LocalizableText.localized),
                    placeholder: .localized(placeholder),
                    displayTextViewBorder: displayTextViewBorder,
                    maxLength: maxLength
                )
            }

            private init(
                text: Binding<AttributedString>,
                invalid: Bool,
                invalidMessage: LocalizableText?,
                placeholder: LocalizableText?,
                displayTextViewBorder: Bool,
                maxLength: Int?
            ) {
                _text = text
                self.invalid = invalid
                self.placeholder = placeholder
                self.maxLength = maxLength.map { Swift.max($0, 0) }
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
                                    enforceMaxLength(previousText: AttributedString())
                                }

                            if !isFocused, let placeholder, text.characters.isEmpty {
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
                    .padding(.vertical, .xxs)
                    .padding(.horizontal, .xs)
                    .background(Material.regular)
                    .contentShape(RoundedRectangle(cornerRadius: .xxs))
                    .clipShape(RoundedRectangle(cornerRadius: .xxs))
                    .overlay(
                        RoundedRectangle(cornerRadius: .xxs)
                            .stroke(
                                borderColor,
                                lineWidth: displayTextViewBorder || invalid ? 2 : 0
                            )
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

                            Text(TextView.characterCount(text.characters.count, maxLength: maxLength, locale: locale))
                                .font(.caption)
                                .foregroundStyle(theme.text2)
                        }
                    }
                }
            }

            /// Cuts text that exceeds the limit, unless it's being composed.
            /// - Parameter previousText: The text before the change, used to find what was inserted.
            private func enforceMaxLength(previousText: AttributedString) {
                guard let maxLength, !isComposing, text.characters.count > maxLength else {
                    return
                }
                var caret: AttributedString.Index?
                // On macOS, SwiftUI also reports the selection of other text views while this one isn't focused.
                if isFocused {
                    caret = switch selection.indices(in: text) {
                        case let .insertionPoint(index): index
                        case let .ranges(ranges): ranges.ranges.last?.upperBound
                    }
                }
                guard let excess = text.characters.excess(over: maxLength, previous: previousText.characters, caret: caret) else {
                    return
                }
                var newText = text
                if caret == nil {
                    newText.removeSubrange(excess)
                } else {
                    newText.transform(updating: &selection) { $0.removeSubrange(excess) }
                }
                text = newText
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
            import Foundation
            import SnapshotPreviews
            import SwiftUI

            @available(iOS 26, macOS 26, *)
            @MainActor enum AttributedTextViewPreviews: PreviewProvider, SnapshotProvider {
                static let defaultLayout: PreviewSnapshotLayout = .device

                @SnapshotBuilder static var snapshots: [PreviewSnapshot] {
                    PreviewSnapshot("empty") {
                        AttributedTextViewPreviewHost(initialText: AttributedString(""))
                    }

                    PreviewSnapshot("filled") {
                        AttributedTextViewPreviewHost(initialText: AttributedString(String.loremIpsum))
                    }

                    PreviewSnapshot("invalid") {
                        AttributedTextViewPreviewHost(
                            initialText: AttributedString(String.loremIpsum),
                            invalid: true,
                            invalidMessage: "Error Message!"
                        )
                    }

                    PreviewSnapshot("placeholder") {
                        AttributedTextViewPreviewHost(
                            initialText: AttributedString(""),
                            placeholder: "Placeholder"
                        )
                    }
                }

                private struct AttributedTextViewPreviewHost: View {
                    @Environment(\.theme) private var theme
                    @State private var text: AttributedString

                    private let invalid: Bool
                    private let invalidMessage: String?
                    private let placeholder: String?

                    init(
                        initialText: AttributedString,
                        invalid: Bool = false,
                        invalidMessage: String? = nil,
                        placeholder: String? = nil
                    ) {
                        _text = State(initialValue: initialText)
                        self.invalid = invalid
                        self.invalidMessage = invalidMessage
                        self.placeholder = placeholder
                    }

                    var body: some View {
                        VStack {
                            AttributedTextView(
                                text: $text,
                                invalid: invalid,
                                invalidMessage: invalidMessage,
                                placeholder: placeholder,
                                maxLength: 3000
                            )
                            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: 300)
                            .padding()
                            Spacer()
                        }
                        .background(theme.backgroundGradient)
                    }
                }
            }
        #endif
    #endif
#endif
