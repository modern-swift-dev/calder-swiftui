#if canImport(SwiftUI)
    import CalderStdLib
    import CalderSwiftUI
    import CalderUIKit
    import Combine
    import RegexBuilder
    import SwiftUI
    #if canImport(UIKit) && !os(watchOS)
        import UIKit
    #endif

    /// A SwiftUI view for inputting integer numbers with optional formatting and validation.
    ///
    /// This view provides a numeric input field that can handle integer values.
    /// External binding changes update the displayed text. A minus sign is accepted while editing.
    /// The field limits typing to a maximum number of integer digits and offers validation feedback.
    /// A bound value with more digits than the limit is displayed in full and keeps its value, and can be
    /// shortened one digit at a time.
    public struct InputNumber: View {

        @Environment(\.theme) var theme
        /// A binding to the optional `Int64` value that the input field represents.
        @Binding public var value: Int64?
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
        /// The maximum number of integer digits allowed for the number input.
        let maxIntegerDigits: Int
        /// The largest digit limit whose numbers always fit in `Int64`.
        private static let maximumIntegerDigits = 18
        /// The number of digits in `Int64.max`, so the display formatter never truncates a bound value.
        private static let int64Digits = 19
        /// A `NumberFormatter` that displays integers without applying the digit limit.
        let numberFormatter: NumberFormatter
        /// A boolean indicating if the current input is considered invalid.
        let invalid: Bool
        /// An optional message to display when the input is invalid.
        let invalidMessage: LocalizableText?

        #if canImport(UIKit) && !os(watchOS)
            /// The locale used to parse decimal input.
            @Environment(\.locale) private var locale
            /// The decimal binding used by the app-compatible initializer.
            private let decimalValue: Binding<Double>?
            /// The keyboard displayed for decimal input.
            let keyboardType: UIKeyboardType
            /// Validation applied to decimal input.
            private let decimalIsValid: (Double) -> Bool
            /// Whether the decimal input displays a border.
            private let decimalShowBorder: Bool
            /// How the decimal input displays a bound value of `0`.
            private let decimalZeroDisplay: ZeroDisplay

            /// How a decimal input field displays a bound value of `0`.
            public enum ZeroDisplay: Sendable {
                /// Displays a bound `0` as "0".
                case number
                /// Leaves the field empty for a bound `0`, so the placeholder shows.
                case placeholder
            }
        #endif

        /// Initializes an `InputNumber` view.
        /// - Parameters:
        ///   - value: A binding to an optional `Int64` value that will be displayed and updated by the input.
        ///   - placeholder: The placeholder text to display when the field is empty. Defaults to an empty string.
        ///   - maxIntegerDigits: The maximum number of integer digits allowed. Defaults to 15. Values are clamped
        ///     to `1...18` so every accepted number fits in `Int64`.
        ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text field. Defaults to `true`.
        ///   - invalid: A boolean indicating if the input is currently in an invalid state, which affects styling. Defaults to `false`.
        ///   - invalidMessage: An optional string message to display when the input is invalid. Defaults to `nil`.
        public init(
            value: Binding<Int64?>,
            placeholder: String = "",
            maxIntegerDigits: Int = 15,
            displayTextViewBorder: Bool = true,
            invalid: Bool = false,
            invalidMessage: String? = nil
        ) {
            self.init(
                value: value,
                placeholder: .verbatim(placeholder),
                maxIntegerDigits: maxIntegerDigits,
                displayTextViewBorder: displayTextViewBorder,
                invalid: invalid,
                invalidMessage: invalidMessage.map(LocalizableText.verbatim)
            )
        }

        /// Initializes an `InputNumber` view with a localized placeholder and invalid message.
        ///
        /// SwiftUI looks up each resource in its bundle and table using the environment's locale.
        /// - Parameters:
        ///   - value: A binding to an optional `Int64` value that will be displayed and updated by the input.
        ///   - placeholder: The localized placeholder text to display when the field is empty.
        ///   - maxIntegerDigits: The maximum number of integer digits allowed. Defaults to 15. Values are clamped
        ///     to `1...18` so every accepted number fits in `Int64`.
        ///   - displayTextViewBorder: A boolean indicating whether to show a border around the text field. Defaults to `true`.
        ///   - invalid: A boolean indicating if the input is currently in an invalid state, which affects styling. Defaults to `false`.
        ///   - invalidMessage: An optional localized message to display when the input is invalid. Defaults to `nil`.
        public init(
            value: Binding<Int64?>,
            placeholder: LocalizedStringResource,
            maxIntegerDigits: Int = 15,
            displayTextViewBorder: Bool = true,
            invalid: Bool = false,
            invalidMessage: LocalizedStringResource? = nil
        ) {
            self.init(
                value: value,
                placeholder: .localized(placeholder),
                maxIntegerDigits: maxIntegerDigits,
                displayTextViewBorder: displayTextViewBorder,
                invalid: invalid,
                invalidMessage: invalidMessage.map(LocalizableText.localized)
            )
        }

        private init(
            value: Binding<Int64?>,
            placeholder: LocalizableText,
            maxIntegerDigits: Int,
            displayTextViewBorder: Bool,
            invalid: Bool,
            invalidMessage: LocalizableText?
        ) {
            self._value = value
            self.placeholder = placeholder
            self.maxIntegerDigits = Swift.min(Swift.max(maxIntegerDigits, 1), Self.maximumIntegerDigits)
            self.displayTextViewBorder = displayTextViewBorder
            self.invalid = invalid
            self.invalidMessage = invalidMessage
            #if canImport(UIKit) && !os(watchOS)
                decimalValue = nil
                keyboardType = .numbersAndPunctuation
                decimalIsValid = { _ in true }
                decimalShowBorder = displayTextViewBorder
                decimalZeroDisplay = .number
            #endif

            let formatter = InputNumber.numberFormatter(maxIntegerDigits: Self.int64Digits)
            numberFormatter = formatter

            if let intValue = value.wrappedValue,
               let text = formatter.string(from: NSNumber(value: intValue)) {
                _textValue = State(initialValue: text)
            } else {
                _textValue = State(initialValue: "")
            }
        }

        #if canImport(UIKit) && !os(watchOS)
            /// Initializes a themed decimal input field.
            ///
            /// The field parses input with the decimal separator of the environment's `locale`, so
            /// "12,5" in `fr_FR` and "12.5" in `en_US` both write `12.5`. Clearing the field writes `0`.
            /// The field rejects text that isn't a number in that locale, such as "abc", instead of
            /// writing `0`. A lone minus sign is accepted while typing and leaves the binding unchanged.
            /// The field also accepts the decimal separator of the device's keyboard (`Locale.current`), and a
            /// minus sign typed as the ASCII hyphen or the Unicode minus sign (U+2212).
            ///
            /// The field reads a number with grouping separators, such as "1,234" in `en_US`, and removes them.
            ///
            /// The field displays the bound value in the same locale without grouping separators or
            /// exponent notation. By default it displays `0` as "0"; pass ``ZeroDisplay/placeholder`` to
            /// leave the field empty instead. Display formatting doesn't round the bound value.
            ///
            /// - Parameters:
            ///   - value: A binding to the decimal value that the field displays and updates.
            ///   - placeholder: The placeholder text displayed when the field is empty.
            ///   - keyboardType: The keyboard displayed while editing. Defaults to `.numbersAndPunctuation`, which has a minus key because the field accepts negative numbers.
            ///   - showBorder: A Boolean value that indicates whether the field displays a border. Defaults to `false`.
            ///   - zeroDisplay: How the field displays a bound value of `0`. Defaults to ``ZeroDisplay/number``.
            ///   - isValid: A closure that returns whether a value is valid. Invalid values use the theme's error color.
            public init(
                value: Binding<Double>,
                placeholder: String,
                keyboardType: UIKeyboardType? = nil,
                showBorder: Bool = false,
                zeroDisplay: ZeroDisplay = .number,
                isValid: @escaping (Double) -> Bool = { _ in true }
            ) {
                self.init(
                    value: value,
                    placeholderText: .verbatim(placeholder),
                    keyboardType: keyboardType,
                    showBorder: showBorder,
                    zeroDisplay: zeroDisplay,
                    isValid: isValid
                )
            }

            /// Initializes a themed decimal input field with a localized placeholder.
            ///
            /// SwiftUI looks up the placeholder in its bundle and table using the environment's locale.
            /// The field parses and displays numbers like the initializer that takes a `String` placeholder.
            ///
            /// - Parameters:
            ///   - value: A binding to the decimal value that the field displays and updates.
            ///   - placeholder: The localized placeholder text displayed when the field is empty.
            ///   - keyboardType: The keyboard displayed while editing. Defaults to `.numbersAndPunctuation`, which has a minus key because the field accepts negative numbers.
            ///   - showBorder: A Boolean value that indicates whether the field displays a border. Defaults to `false`.
            ///   - zeroDisplay: How the field displays a bound value of `0`. Defaults to ``ZeroDisplay/number``.
            ///   - isValid: A closure that returns whether a value is valid. Invalid values use the theme's error color.
            public init(
                value: Binding<Double>,
                placeholder: LocalizedStringResource,
                keyboardType: UIKeyboardType? = nil,
                showBorder: Bool = false,
                zeroDisplay: ZeroDisplay = .number,
                isValid: @escaping (Double) -> Bool = { _ in true }
            ) {
                self.init(
                    value: value,
                    placeholderText: .localized(placeholder),
                    keyboardType: keyboardType,
                    showBorder: showBorder,
                    zeroDisplay: zeroDisplay,
                    isValid: isValid
                )
            }

            private init(
                value: Binding<Double>,
                placeholderText: LocalizableText,
                keyboardType: UIKeyboardType?,
                showBorder: Bool,
                zeroDisplay: ZeroDisplay,
                isValid: @escaping (Double) -> Bool
            ) {
                _value = .constant(nil)
                _textValue = State(initialValue: Self.decimalText(for: value.wrappedValue, zeroDisplay: zeroDisplay, locale: .current))
                placeholder = placeholderText
                displayTextViewBorder = showBorder
                maxIntegerDigits = 15
                numberFormatter = Self.numberFormatter(maxIntegerDigits: 15)
                invalid = false
                invalidMessage = nil
                decimalValue = value
                self.keyboardType = keyboardType ?? .numbersAndPunctuation
                decimalIsValid = isValid
                decimalShowBorder = showBorder
                decimalZeroDisplay = zeroDisplay
            }

            /// Initializes a themed decimal input field with its placeholder first.
            ///
            /// The field parses input with the decimal separator of the environment's `locale`.
            /// The field rejects text that isn't a number in that locale. The field displays
            /// the bound value without grouping separators or exponent notation, and displays `0`
            /// as configured by `zeroDisplay`.
            ///
            /// - Parameters:
            ///   - placeholder: The placeholder text displayed when the field is empty.
            ///   - value: A binding to the decimal value that the field displays and updates.
            ///   - keyboardType: The keyboard displayed while editing. Defaults to `.numbersAndPunctuation`, which has a minus key because the field accepts negative numbers.
            ///   - showBorder: A Boolean value that indicates whether the field displays a border. Defaults to `false`.
            ///   - zeroDisplay: How the field displays a bound value of `0`. Defaults to ``ZeroDisplay/number``.
            ///   - isValid: A closure that returns whether a value is valid. Invalid values use the theme's error color.
            public init(
                _ placeholder: String,
                value: Binding<Double>,
                keyboardType: UIKeyboardType? = nil,
                showBorder: Bool = false,
                zeroDisplay: ZeroDisplay = .number,
                isValid: @escaping (Double) -> Bool = { _ in true }
            ) {
                self.init(
                    value: value,
                    placeholder: placeholder,
                    keyboardType: keyboardType,
                    showBorder: showBorder,
                    zeroDisplay: zeroDisplay,
                    isValid: isValid
                )
            }

            /// Initializes a themed decimal input field with its localized placeholder first.
            ///
            /// SwiftUI looks up the placeholder in its bundle and table using the environment's locale.
            /// The field parses and displays numbers like the initializer that takes a `String` placeholder.
            ///
            /// - Parameters:
            ///   - placeholder: The localized placeholder text displayed when the field is empty.
            ///   - value: A binding to the decimal value that the field displays and updates.
            ///   - keyboardType: The keyboard displayed while editing. Defaults to `.numbersAndPunctuation`, which has a minus key because the field accepts negative numbers.
            ///   - showBorder: A Boolean value that indicates whether the field displays a border. Defaults to `false`.
            ///   - zeroDisplay: How the field displays a bound value of `0`. Defaults to ``ZeroDisplay/number``.
            ///   - isValid: A closure that returns whether a value is valid. Invalid values use the theme's error color.
            public init(
                _ placeholder: LocalizedStringResource,
                value: Binding<Double>,
                keyboardType: UIKeyboardType? = nil,
                showBorder: Bool = false,
                zeroDisplay: ZeroDisplay = .number,
                isValid: @escaping (Double) -> Bool = { _ in true }
            ) {
                self.init(
                    value: value,
                    placeholder: placeholder,
                    keyboardType: keyboardType,
                    showBorder: showBorder,
                    zeroDisplay: zeroDisplay,
                    isValid: isValid
                )
            }
        #endif

        /// The content and behavior of the view.
        public var body: some View {
            #if canImport(UIKit) && !os(watchOS)
                if let decimalValue {
                    decimalBody(value: decimalValue)
                } else {
                    integerBody
                }
            #else
                integerBody
            #endif
        }

        private var integerBody: some View {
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
                    let newText = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !isValidInput(text: newText, replacing: oldValue) {
                        replaceText(newValue, with: oldValue)
                        return
                    }
                    if newText != newValue {
                        replaceText(newValue, with: newText)
                    }

                    let newDoubleValue = parseInput(newText)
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
                if parseInput(textValue) != newValue, !(isFocused && isPartialInput(textValue)) {
                    textValue = formattedText(for: newValue)
                }
            }
            .onChange(of: isFocused) {
                if !isFocused {
                    textValue = formattedText(for: value)
                }
            }
        }

        /// Returns whether valid text is only the start of a number, such as a lone sign.
        private func isPartialInput(_ text: String) -> Bool {
            !text.isEmpty && parseInput(text) == nil
        }

        /// Displays `newText` instead of the text the user has just edited and keeps the caret in place.
        private func replaceText(_ text: String, with newText: String) {
            selection = TextSelection.caret(movedFrom: selection, in: text, to: newText)
            textValue = newText
        }

        #if canImport(UIKit) && !os(watchOS)
            private func decimalBody(value: Binding<Double>) -> some View {
                decimalTextField
                    .focused($isFocused)
                    .keyboardType(keyboardType)
                    .textFieldStyle(.plain)
                    .foregroundStyle(decimalIsValid(value.wrappedValue) ? theme.text1 : theme.error)
                    .padding(.spacingSmall)
                    .background(Material.thick)
                    .contentShape(RoundedRectangle(cornerRadius: .spacingSmall))
                    .clipShape(RoundedRectangle(cornerRadius: .spacingSmall))
                    .overlay {
                        RoundedRectangle(cornerRadius: .spacingSmall)
                            .stroke(decimalShowBorder ? theme.text3 : theme.transparent, lineWidth: 1)
                    }
                    .onChange(of: textValue, initial: false) { oldValue, newValue in
                        // A formatted binding update must not round the source value.
                        guard oldValue != newValue, newValue != Self.decimalText(for: value.wrappedValue, zeroDisplay: decimalZeroDisplay, locale: locale) else {
                            return
                        }
                        let newText = Self.editableDecimalText(newValue, locale: locale, keyboardLocale: .current)
                        // Reject text that isn't a number in the current locale instead of storing a stale or zero value.
                        guard Self.acceptsDecimalText(newText, locale: locale, keyboardLocale: .current) else {
                            replaceText(newValue, with: oldValue)
                            return
                        }
                        if newText != newValue {
                            replaceText(newValue, with: newText)
                        }
                        // A lone minus sign starts a negative number and leaves the binding unchanged.
                        guard let parsedValue = Self.parseDecimal(newText, locale: locale, keyboardLocale: .current) else {
                            return
                        }

                        value.wrappedValue = parsedValue
                        // A binding can store another value, for example to clamp it.
                        if value.wrappedValue != parsedValue {
                            replaceText(newText, with: Self.decimalText(for: value.wrappedValue, zeroDisplay: decimalZeroDisplay, locale: locale))
                        }
                    }
                    .onChange(of: value.wrappedValue, initial: false) { _, newValue in
                        if Self.parseDecimal(textValue, locale: locale, keyboardLocale: .current) != newValue {
                            textValue = Self.decimalText(for: newValue, zeroDisplay: decimalZeroDisplay, locale: locale)
                        }
                    }
                    // The initial update replaces text created before the environment's locale was available.
                    .onChange(of: locale, initial: true) {
                        textValue = Self.decimalText(for: value.wrappedValue, zeroDisplay: decimalZeroDisplay, locale: locale)
                    }
                    .onChange(of: isFocused) {
                        if !isFocused {
                            textValue = Self.decimalText(for: value.wrappedValue, zeroDisplay: decimalZeroDisplay, locale: locale)
                        }
                    }
            }

            private var decimalTextField: some View {
                #if os(tvOS)
                    TextField(text: $textValue) {
                        placeholder.text
                    }
                #else
                    TextField(text: $textValue, selection: $selection) {
                        placeholder.text
                    }
                #endif
            }

            /// Formats a decimal value for display, leaving the field empty for `0` when requested.
            /// - Parameters:
            ///   - value: The value to format.
            ///   - zeroDisplay: How to display a value of `0`.
            ///   - locale: The locale whose decimal separator the text uses.
            /// - Returns: The text the field displays.
            static func decimalText(for value: Double, zeroDisplay: ZeroDisplay, locale: Locale) -> String {
                if value == 0, zeroDisplay == .placeholder {
                    return ""
                }
                return formatDecimal(value, locale: locale)
            }
        #endif

        /// Parses decimal text using the separators of a locale.
        ///
        /// A leading ASCII hyphen or Unicode minus sign (U+2212) marks a negative number. A decimal separator
        /// without digits, with or without a minus sign, is `0`, so typing ".5" can start with its separator.
        /// - Parameters:
        ///   - text: The text to parse.
        ///   - locale: The locale whose decimal separator the text uses.
        ///   - keyboardLocale: The locale of the keyboard that typed the text. Its decimal separator is accepted
        ///     in addition to the separator of `locale`. Defaults to `nil`.
        /// - Returns: `0` for empty text or a lone separator, the parsed value, or `nil` when the whole text is not a number in `locale`.
        static func parseDecimal(_ text: String, locale: Locale, keyboardLocale: Locale? = nil) -> Double? {
            var text = removingDirectionMarks(text)
            if text.isEmpty {
                return 0
            }
            if let separator = locale.decimalSeparator {
                for otherSeparator in decimalSeparators(locale: locale, keyboardLocale: keyboardLocale) {
                    text = text.replacingOccurrences(of: otherSeparator, with: separator)
                }
            }
            if let separator = locale.decimalSeparator, ["", "-", "\u{2212}"].contains(where: { text == $0 + separator }) {
                return 0
            }
            return decimalFormatter(locale: locale).number(from: text)?.doubleValue
        }

        /// Returns whether decimal text is a number in a locale or a lone minus sign typed before one.
        /// - Parameters:
        ///   - text: The text to check.
        ///   - locale: The locale whose decimal separator the text uses.
        ///   - keyboardLocale: The locale of the keyboard that typed the text. Defaults to `nil`.
        /// - Returns: `true` when the field accepts the text.
        static func acceptsDecimalText(_ text: String, locale: Locale, keyboardLocale: Locale? = nil) -> Bool {
            ["-", "\u{2212}"].contains(removingDirectionMarks(text)) || parseDecimal(text, locale: locale, keyboardLocale: keyboardLocale) != nil
        }

        /// Removes the invisible direction marks (U+200E, U+200F, and U+061C) that locales such as Hebrew, Arabic,
        /// and Persian put before a minus sign.
        private static func removingDirectionMarks(_ text: String) -> String {
            text.replacing(/[\u{200E}\u{200F}\u{61C}]/.matchingSemantics(.unicodeScalar), with: "")
        }

        /// Removes the surrounding whitespace and line breaks of pasted text, and the grouping separators from a
        /// number written with them, such as "1,234" in `en_US`.
        /// - Parameters:
        ///   - text: The text to convert.
        ///   - locale: The locale whose separators the text uses.
        ///   - keyboardLocale: The locale of the keyboard that typed the text. A number that uses its decimal
        ///     separator isn't a grouped number.
        /// - Returns: The text to check and display. It isn't always a number.
        static func editableDecimalText(_ text: String, locale: Locale, keyboardLocale: Locale) -> String {
            let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            // Some locales group digits with a space, and the formatter reads a line break as one.
            guard !acceptsDecimalText(text, locale: locale, keyboardLocale: keyboardLocale),
                  !text.contains(where: \.isNewline),
                  let value = decimalFormatter(locale: locale, usesGroupingSeparator: true).number(from: text)?.doubleValue else {
                return text
            }
            return formatDecimal(value, locale: locale)
        }

        /// The decimal separators accepted in typed text: those of the locale and the keyboard, and the
        /// Arabic separator (U+066B), which has no other meaning in any locale.
        static func decimalSeparators(locale: Locale, keyboardLocale: Locale?) -> [String] {
            [locale.decimalSeparator, keyboardLocale?.decimalSeparator, "\u{66B}"].compactMap(\.self)
        }

        /// Formats a decimal value for editing using the separators of a locale.
        ///
        /// The text has no grouping separators or exponent notation, so it parses back with
        /// ``parseDecimal(_:locale:)``. Zero is formatted as "0".
        /// - Parameters:
        ///   - value: The value to format.
        ///   - locale: The locale whose decimal separator the text uses.
        ///   - maxFractionDigits: The number of fraction digits the text is rounded to. Defaults to 15.
        /// - Returns: The formatted text.
        static func formatDecimal(_ value: Double, locale: Locale, maxFractionDigits: Int = 15) -> String {
            let formatter = decimalFormatter(locale: locale)
            formatter.maximumFractionDigits = maxFractionDigits
            return formatter.string(from: NSNumber(value: value)) ?? ""
        }

        /// Creates a formatter for decimal text in a locale, by default without grouping separators.
        private static func decimalFormatter(locale: Locale, usesGroupingSeparator: Bool = false) -> NumberFormatter {
            let formatter = NumberFormatter()
            formatter.locale = locale
            formatter.numberStyle = .decimal
            formatter.usesGroupingSeparator = usesGroupingSeparator
            formatter.maximumFractionDigits = 15
            return formatter
        }

        /// Formats a binding update for display, clearing the field for an absent value.
        func formattedText(for value: Int64?) -> String {
            guard let value else {
                return ""
            }
            return numberFormatter.string(from: NSNumber(value: value)) ?? ""
        }

        /// Parses the input text into an optional `Int64` value.
        /// - Parameter input: The string to parse.
        /// - Returns: The value, or `nil` when the text isn't an integer or doesn't fit in `Int64`.
        func parseInput(_ input: String) -> Int64? {
            // `Int64` reads only ASCII digits.
            Int64(input.map { $0.wholeNumberValue.map(String.init) ?? String($0) }.joined())
        }

        /// Validates if the input text is in a valid format for an integer.
        /// - Parameters:
        ///   - text: The string to validate.
        ///   - previousText: The text before the edit. An edit that shortens it is valid even when the
        ///     number has more digits than the limit, so a long bound value can be deleted.
        /// - Returns: `true` if the input is valid, `false` otherwise.
        func isValidInput(text: String, replacing previousText: String = "") -> Bool {
            if text.isEmpty || text == "-" {
                return true
            }

            let regex = Regex {
                Optionally {
                    "-"
                }
                OneOrMore {
                    .digit
                }
            }
            guard text.wholeMatch(of: regex) != nil, parseInput(text) != nil else {
                return false
            }
            return text.count(where: \.isNumber) <= maxIntegerDigits || text.count < previousText.count
        }

        /// Creates and returns a `NumberFormatter` configured for integer input.
        /// - Parameter maxIntegerDigits: The maximum number of integer digits for the formatter.
        /// - Returns: A configured `NumberFormatter` instance.
        static func numberFormatter(maxIntegerDigits: Int) -> NumberFormatter {
            let formatter = NumberFormatter()
            formatter.locale = .posix
            formatter.numberStyle = .decimal
            formatter.decimalSeparator = "."
            formatter.groupingSeparator = ""
            formatter.usesGroupingSeparator = false
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
            formatter.minimumIntegerDigits = 1
            formatter.maximumIntegerDigits = maxIntegerDigits
            return formatter
        }

    }

#endif

#if DEBUG
    #if canImport(SwiftUI)
        import SnapshotPreviews
        import SwiftUI

        @MainActor enum InputNumberPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device

            @SnapshotBuilder static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("default") {
                    InputNumberPreviewHost()
                }

                #if canImport(UIKit) && !os(watchOS)
                    PreviewSnapshot("decimal") {
                        DecimalInputNumberPreviewHost()
                    }
                #endif
            }

            private struct InputNumberPreviewHost: View {
                @Environment(\.theme) private var theme
                @State private var value: Int64? = 13

                var body: some View {
                    VStack {
                        InputNumber(value: $value, displayTextViewBorder: true)
                            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: 60)
                        Spacer()
                    }
                    .padding()
                    .background(theme.backgroundGradient)
                }
            }

            #if canImport(UIKit) && !os(watchOS)
                private struct DecimalInputNumberPreviewHost: View {
                    @Environment(\.theme) private var theme
                    @State private var validValue = 13.5
                    @State private var invalidValue = -1.0

                    var body: some View {
                        VStack(spacing: .spacingSmall) {
                            InputNumber(value: $validValue, placeholder: "Amount", showBorder: true)
                            InputNumber("Positive amount", value: $invalidValue, isValid: { $0 >= 0 })
                            Spacer()
                        }
                        .padding()
                        .background(theme.backgroundGradient)
                    }
                }
            #endif
        }
    #endif
#endif
