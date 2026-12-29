#if canImport(SwiftUI)
    import CalderStdLib
    import CalderSwiftUI
    import Combine
    import SwiftUI

    /// A SwiftUI view for inputting decimal numbers with optional formatting and validation.
    ///
    /// This view provides a numeric input field that can handle decimal values.
    /// The field parses and displays numbers with the decimal separator of the environment's `locale`, so
    /// "12,5" in `fr_FR` and "12.5" in `en_US` both store `12.5`. It also accepts the decimal separator of the
    /// device's keyboard (`Locale.current`) and the Arabic one (U+066B). It reads a number with grouping
    /// separators, such as "1,234" in `en_US`, and removes them.
    ///
    /// External binding changes update the displayed text. A minus sign is accepted while editing.
    /// The field enforces a maximum number of fraction digits and offers validation feedback.
    public struct InputDecimal: View {

        @Environment(\.theme) var theme
        /// The locale used to parse and display numbers.
        @Environment(\.locale) private var locale
        /// A binding to the optional `Double` value that the input field represents.
        @Binding public var value: Double?
        /// The internal `String` representation of the input value, used for text field display.
        @State var textValue: String
        /// The selection of the text field, used to keep the caret in place when the field replaces its text.
        @State private var selection: TextSelection?
        /// Whether the text field has focus.
        @FocusState private var isFocused: Bool

        /// The placeholder text displayed when the input field is empty.
        let placeholder: LocalizableText
        /// A boolean indicating whether to display a border around the text view.
        let displayTextViewBorder: Bool
        /// The maximum number of fraction digits allowed for the decimal input.
        let maxFractionDigits: Int
        /// A boolean indicating if the current input is considered invalid.
        let invalid: Bool
        /// An optional message to display when the input is invalid.
        let invalidMessage: LocalizableText?

        /// Initializes an `InputDecimal` view.
        /// - Parameters:
        ///   - value: A binding to an optional `Double` value that will be displayed and updated by the input.
        ///   - placeholder: The placeholder text to display when the field is empty. Defaults to an empty string.
        ///   - maxFractionDigits: The maximum number of digits allowed after the decimal point. Defaults to 15.
        ///     Negative values are treated as `0`.
        ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text field. Defaults to `true`.
        ///   - invalid: A boolean indicating if the input is currently in an invalid state, which affects styling. Defaults to `false`.
        ///   - invalidMessage: An optional string message to display when the input is invalid. Defaults to `nil`.
        public init(
            value: Binding<Double?>,
            placeholder: String = "",
            maxFractionDigits: Int = 15,
            displayTextViewBorder: Bool = true,
            invalid: Bool = false,
            invalidMessage: String? = nil
        ) {
            self.init(
                value: value,
                placeholder: .verbatim(placeholder),
                maxFractionDigits: maxFractionDigits,
                displayTextViewBorder: displayTextViewBorder,
                invalid: invalid,
                invalidMessage: invalidMessage.map(LocalizableText.verbatim)
            )
        }

        /// Initializes an `InputDecimal` view with a localized placeholder and invalid message.
        ///
        /// SwiftUI looks up each resource in its bundle and table using the environment's locale.
        /// - Parameters:
        ///   - value: A binding to an optional `Double` value that will be displayed and updated by the input.
        ///   - placeholder: The localized placeholder text to display when the field is empty.
        ///   - maxFractionDigits: The maximum number of digits allowed after the decimal point. Defaults to 15.
        ///     Negative values are treated as `0`.
        ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text field. Defaults to `true`.
        ///   - invalid: A boolean indicating if the input is currently in an invalid state, which affects styling. Defaults to `false`.
        ///   - invalidMessage: An optional localized message to display when the input is invalid. Defaults to `nil`.
        public init(
            value: Binding<Double?>,
            placeholder: LocalizedStringResource,
            maxFractionDigits: Int = 15,
            displayTextViewBorder: Bool = true,
            invalid: Bool = false,
            invalidMessage: LocalizedStringResource? = nil
        ) {
            self.init(
                value: value,
                placeholder: .localized(placeholder),
                maxFractionDigits: maxFractionDigits,
                displayTextViewBorder: displayTextViewBorder,
                invalid: invalid,
                invalidMessage: invalidMessage.map(LocalizableText.localized)
            )
        }

        private init(
            value: Binding<Double?>,
            placeholder: LocalizableText,
            maxFractionDigits: Int,
            displayTextViewBorder: Bool,
            invalid: Bool,
            invalidMessage: LocalizableText?
        ) {
            self._value = value
            self.placeholder = placeholder
            self.maxFractionDigits = Swift.max(maxFractionDigits, 0)
            self.displayTextViewBorder = displayTextViewBorder
            self.invalid = invalid
            self.invalidMessage = invalidMessage

            textValue = Self.formattedText(for: value.wrappedValue, locale: .current, maxFractionDigits: self.maxFractionDigits)
        }

        /// The content and behavior of the view.
        public var body: some View {
            InputText(
                text: $textValue,
                selection: $selection,
                placeholderText: placeholder,
                displayTextViewBorder: displayTextViewBorder,
                invalid: invalid,
                invalidMessageText: invalidMessage
            )
            #if !os(macOS) && !os(watchOS)
            .keyboardType(.numbersAndPunctuation)
            #endif
            .focused($isFocused)
            .onChange(of: textValue, initial: false) { oldValue, newValue in
                if oldValue != newValue {
                    // A formatted binding update must not round or truncate the source value.
                    if newValue == formattedText(for: value) {
                        return
                    }
                    let newText = InputNumber.editableDecimalText(newValue, locale: locale, keyboardLocale: .current)
                    if !isValidInput(text: newText, locale: locale) {
                        replaceText(newValue, with: oldValue)
                        return
                    }
                    if newText != newValue {
                        replaceText(newValue, with: newText)
                    }

                    let newDoubleValue = parseInput(newText, locale: locale)
                    if value != newDoubleValue {
                        value = newDoubleValue
                        // A binding can store another value, for example to clamp it.
                        if value != newDoubleValue, !isPartialInput(newText) {
                            replaceText(newText, with: formattedText(for: value))
                        }
                    }
                }
            }
            .onChange(of: value, initial: false) { _, newValue in
                // A lone sign stores `nil`, which a binding can replace with a number. Keep the sign while editing.
                if parseInput(textValue, locale: locale) != newValue, !(isFocused && isPartialInput(textValue)) {
                    textValue = formattedText(for: newValue)
                }
            }
            // The initial update replaces text created before the environment's locale was available.
            .onChange(of: locale, initial: true) {
                textValue = formattedText(for: value)
            }
            .onChange(of: isFocused) {
                if !isFocused {
                    textValue = formattedText(for: value)
                }
            }
        }

        /// Returns whether valid text is only the start of a number, such as a lone sign.
        private func isPartialInput(_ text: String) -> Bool {
            !text.isEmpty && parseInput(text, locale: locale) == nil
        }

        /// Displays `newText` instead of the text the user has just edited and keeps the caret in place.
        private func replaceText(_ text: String, with newText: String) {
            selection = TextSelection.caret(movedFrom: selection, in: text, to: newText)
            textValue = newText
        }

        private func formattedText(for value: Double?) -> String {
            Self.formattedText(for: value, locale: locale, maxFractionDigits: maxFractionDigits)
        }

        /// Formats a value for display, clearing the field for an absent value.
        /// - Parameters:
        ///   - value: The value to format.
        ///   - locale: The locale whose decimal separator the text uses.
        ///   - maxFractionDigits: The number of fraction digits the text is rounded to.
        /// - Returns: The text the field displays.
        static func formattedText(for value: Double?, locale: Locale, maxFractionDigits: Int) -> String {
            guard let value else {
                return ""
            }
            return InputNumber.formatDecimal(value, locale: locale, maxFractionDigits: maxFractionDigits)
        }

        /// Parses the input text into an optional `Double` value.
        /// - Parameters:
        ///   - input: The string to parse.
        ///   - locale: The locale whose decimal separator the text uses.
        /// - Returns: The value, or `nil` when the text has no digits or isn't a number in `locale`.
        func parseInput(_ input: String, locale: Locale) -> Double? {
            guard input.contains(where: \.isNumber) else {
                return nil
            }
            return InputNumber.parseDecimal(input, locale: locale, keyboardLocale: .current)
        }

        /// Validates if the input text is in a valid format for a decimal or integer.
        ///
        /// The integer digits are optional before a decimal separator, so ".5" can be typed one key at a time.
        /// - Parameters:
        ///   - text: The string to validate.
        ///   - locale: The locale whose decimal separator the text uses.
        /// - Returns: `true` if the input is valid, `false` otherwise.
        func isValidInput(text: String, locale: Locale) -> Bool {
            // The number parser reads letters as an exponent, as in "1e5".
            guard !text.contains(where: \.isLetter), InputNumber.acceptsDecimalText(text, locale: locale, keyboardLocale: .current) else {
                return false
            }
            let separators = InputNumber.decimalSeparators(locale: locale, keyboardLocale: .current)
            let fraction = separators.lazy.compactMap { text.range(of: $0) }.first.map { text[$0.upperBound...] } ?? ""
            return fraction.count <= maxFractionDigits
        }
    }

#endif

#if DEBUG
    #if canImport(SwiftUI)
        import SnapshotPreviews
        import SwiftUI

        @MainActor enum InputDecimalPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device

            @SnapshotBuilder static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("default") {
                    InputDecimalPreviewHost()
                }
            }

            private struct InputDecimalPreviewHost: View {
                @Environment(\.theme) private var theme
                @State private var value: Double? = 13.25

                var body: some View {
                    VStack {
                        InputDecimal(value: $value, displayTextViewBorder: true)
                            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: 60)
                        Spacer()
                    }
                    .padding()
                    .background(theme.backgroundGradient)
                }
            }
        }
    #endif
#endif
