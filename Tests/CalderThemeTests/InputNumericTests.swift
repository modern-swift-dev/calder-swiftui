#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    import CalderStdLib
    @testable import CalderTheme
    import SwiftUI
    import Testing

    @MainActor struct InputNumericTests {
        private let english = Locale(identifier: "en_US")
        private let french = Locale(identifier: "fr_FR")

        @Test func `input decimal initializes text value from binding`() {
            var value: Double? = 12.34
            let input = InputDecimal(
                value: Binding(get: { value }, set: { value = $0 }),
                placeholder: "Amount",
                maxFractionDigits: 2,
                displayTextViewBorder: false,
                invalid: true,
                invalidMessage: "Invalid"
            )

            #expect(input.textValue == "12.34")
            #expect(input.placeholder == .verbatim("Amount"))
            #expect(input.maxFractionDigits == 2)
            #expect(!input.displayTextViewBorder)
            #expect(input.invalid)
            #expect(input.invalidMessage == .verbatim("Invalid"))
            _ = input.body
        }

        @Test func `input decimal parses trailing separator and empty values`() {
            var value: Double?
            let input = InputDecimal(value: Binding(get: { value }, set: { value = $0 }), maxFractionDigits: 3)

            #expect(input.parseInput("12.5", locale: english) == 12.5)
            #expect(input.parseInput("12,5", locale: french) == 12.5)
            #expect(input.parseInput("12.", locale: english) == 12)
            #expect(input.parseInput("12,", locale: french) == 12)
            #expect(input.parseInput("", locale: english) == nil)
        }

        @Test func `input decimal validates maximum fraction digits and sign`() {
            var value: Double?
            let input = InputDecimal(value: Binding(get: { value }, set: { value = $0 }), maxFractionDigits: 2)

            #expect(input.isValidInput(text: "", locale: english))
            #expect(input.isValidInput(text: "12", locale: english))
            #expect(input.isValidInput(text: "-12", locale: english))
            #expect(input.isValidInput(text: "12.34", locale: english))
            #expect(input.isValidInput(text: "12,34", locale: french))
            #expect(!input.isValidInput(text: "12.345", locale: english))
            #expect(!input.isValidInput(text: "abc", locale: english))
            #expect(!input.isValidInput(text: "12.3.4", locale: english))
        }

        @Test func `input number initializes text value from binding`() {
            var value: Int64? = 123
            let input = InputNumber(
                value: Binding(get: { value }, set: { value = $0 }),
                placeholder: "Count",
                maxIntegerDigits: 4,
                displayTextViewBorder: false,
                invalid: true,
                invalidMessage: "Invalid"
            )

            #expect(input.textValue == "123")
            #expect(input.placeholder == .verbatim("Count"))
            #expect(input.maxIntegerDigits == 4)
            #expect(!input.displayTextViewBorder)
            #expect(input.invalid)
            #expect(input.invalidMessage == .verbatim("Invalid"))
            _ = input.body
        }

        @Test func `input number parses integer and empty values`() {
            var value: Int64?
            let input = InputNumber(value: Binding(get: { value }, set: { value = $0 }), maxIntegerDigits: 3)

            #expect(input.parseInput("123") == 123)
            #expect(input.parseInput("-123") == -123)
            #expect(input.parseInput("") == nil)
        }

        @Test func `input number validates maximum integer digits and sign`() {
            var value: Int64?
            let input = InputNumber(value: Binding(get: { value }, set: { value = $0 }), maxIntegerDigits: 3)

            #expect(input.isValidInput(text: ""))
            #expect(input.isValidInput(text: "123"))
            #expect(input.isValidInput(text: "-123"))
            #expect(!input.isValidInput(text: "1234"))
            #expect(!input.isValidInput(text: "12.3"))
            #expect(!input.isValidInput(text: "abc"))
        }

        @Test func `optional numeric binding updates format replacements and clear absent values`() {
            let integer = InputNumber(value: .constant(12))
            #expect(integer.formattedText(for: 34) == "34")
            #expect(integer.formattedText(for: nil) == "")

            #expect(InputDecimal.formattedText(for: 34.25, locale: english, maxFractionDigits: 2) == "34.25")
            #expect(InputDecimal.formattedText(for: nil, locale: english, maxFractionDigits: 2) == "")
        }

        @Test func `numeric inputs accept each step when typing a negative number`() {
            let integer = InputNumber(value: .constant(nil))
            let decimal = InputDecimal(value: .constant(nil))

            for text in ["", "-", "-1", "-12"] {
                #expect(integer.isValidInput(text: text))
                #expect(decimal.isValidInput(text: text, locale: english))
            }
            #expect(integer.parseInput("-") == nil)
            #expect(decimal.parseInput("-", locale: english) == nil)
            #expect(integer.parseInput("-12") == -12)
            #expect(decimal.parseInput("-12.5", locale: english) == -12.5)
        }

        @Test(arguments: [
            ("en_US", ["", ".", ".5", ".25"], 0.25),
            ("fr_FR", ["", ",", ",5", ",25"], 0.25),
            ("en_US", ["", "-", "-.", "-.5"], -0.5)
        ])
        func `input decimal accepts each step when typing a leading separator`(localeIdentifier: String, steps: [String], expected: Double) throws {
            let locale = Locale(identifier: localeIdentifier)
            let input = InputDecimal(value: .constant(nil), maxFractionDigits: 2)

            for text in steps {
                #expect(input.isValidInput(text: text, locale: locale), "\(text)")
            }
            #expect(try input.parseInput(#require(steps.last), locale: locale) == expected)
            #expect(input.parseInput(steps[1], locale: locale) == nil)
            #expect(!input.isValidInput(text: ".255", locale: english))
            #expect(!input.isValidInput(text: "..", locale: english))
            #expect(!input.isValidInput(text: ".,5", locale: english))
        }

        @Test(arguments: [
            ("en_US", "en_US", ["", ".", ".5"], 0.5),
            ("fr_FR", "fr_FR", ["", ",", ",5"], 0.5),
            ("en_US", "fr_FR", ["", ",", ",5"], 0.5),
            ("en_US", "en_US", ["", "-", "-.", "-.5"], -0.5),
            ("sv_SE", "sv_SE", ["", "\u{2212}", "\u{2212},", "\u{2212},5"], -0.5)
        ])
        func `double input accepts each step when typing a leading separator`(
            localeIdentifier: String,
            keyboardIdentifier: String,
            steps: [String],
            expected: Double
        ) throws {
            let locale = Locale(identifier: localeIdentifier)
            let keyboard = Locale(identifier: keyboardIdentifier)

            for text in steps {
                #expect(InputNumber.acceptsDecimalText(text, locale: locale, keyboardLocale: keyboard), "\(text)")
            }
            #expect(InputNumber.parseDecimal(steps[steps.count - 2], locale: locale, keyboardLocale: keyboard) == 0)
            #expect(try InputNumber.parseDecimal(#require(steps.last), locale: locale, keyboardLocale: keyboard) == expected)
        }

        @Test func `double input rejects a lone separator of another locale`() {
            #expect(!InputNumber.acceptsDecimalText(".", locale: Locale(identifier: "fr_FR")))
            #expect(!InputNumber.acceptsDecimalText("..", locale: Locale(identifier: "en_US")))
        }

        @Test(arguments: [
            ("en_US", "12.5", 12.5),
            ("fr_FR", "12,5", 12.5),
            ("en_US", "-3", -3),
            ("fr_FR", "-3", -3),
            ("en_US", "12.", 12),
            ("fr_FR", "12,", 12)
        ])
        func `double input parses text in the given locale`(localeIdentifier: String, text: String, expected: Double) {
            #expect(InputNumber.parseDecimal(text, locale: Locale(identifier: localeIdentifier)) == expected)
        }

        @Test(arguments: ["en_US", "fr_FR"])
        func `double input treats empty text as zero`(localeIdentifier: String) {
            #expect(InputNumber.parseDecimal("", locale: Locale(identifier: localeIdentifier)) == 0)
        }

        @Test(arguments: [
            ("en_US", "abc"),
            ("en_US", "-"),
            ("en_US", "12abc"),
            ("en_US", "12,5"),
            ("fr_FR", "abc"),
            ("fr_FR", "-"),
            ("fr_FR", "12.5"),
            ("fr_FR", "12,5,6")
        ])
        func `double input rejects text that is not a number in the given locale`(localeIdentifier: String, text: String) {
            #expect(InputNumber.parseDecimal(text, locale: Locale(identifier: localeIdentifier)) == nil)
        }

        @Test(arguments: [
            ("en_US", "", true),
            ("en_US", "-", true),
            ("en_US", "12.", true),
            ("en_US", "12.5", true),
            ("fr_FR", "-", true),
            ("fr_FR", "12,", true),
            ("fr_FR", "12,5", true),
            ("en_US", "abc", false),
            ("en_US", "12,5", false),
            ("fr_FR", "12.5", false),
            ("fr_FR", "--", false)
        ])
        func `double input accepts only numbers and editing states in the given locale`(localeIdentifier: String, text: String, accepted: Bool) {
            #expect(InputNumber.acceptsDecimalText(text, locale: Locale(identifier: localeIdentifier)) == accepted)
        }

        @Test(arguments: [
            ("en_US", "\u{2212}3", -3),
            ("en_US", "\u{2212}3.5", -3.5),
            ("sv_SE", "-3", -3),
            ("sv_SE", "\u{2212}3,5", -3.5),
            ("sv_SE", "3,5", 3.5)
        ])
        func `double input accepts the ASCII hyphen and the Unicode minus sign`(localeIdentifier: String, text: String, expected: Double) {
            let locale = Locale(identifier: localeIdentifier)

            #expect(InputNumber.parseDecimal(text, locale: locale) == expected)
            #expect(InputNumber.acceptsDecimalText(text, locale: locale))
        }

        @Test(arguments: ["en_US", "sv_SE"])
        func `double input accepts either minus sign alone while typing`(localeIdentifier: String) {
            let locale = Locale(identifier: localeIdentifier)

            #expect(InputNumber.acceptsDecimalText("-", locale: locale))
            #expect(InputNumber.acceptsDecimalText("\u{2212}", locale: locale))
            #expect(!InputNumber.acceptsDecimalText("--3", locale: locale))
            #expect(!InputNumber.acceptsDecimalText("-\u{2212}3", locale: locale))
        }

        @Test func `double input formatted negative values in a Unicode minus locale parse back`() {
            let locale = Locale(identifier: "sv_SE")

            for value in [-3.0, -3.25, 12.5] {
                #expect(InputNumber.parseDecimal(InputNumber.formatDecimal(value, locale: locale), locale: locale) == value)
            }
        }

        @Test(arguments: [
            ("en_US", "fr_FR", "12,5", 12.5),
            ("en_US", "fr_FR", "12.5", 12.5),
            ("fr_FR", "en_US", "12.5", 12.5),
            ("fr_FR", "en_US", "12,5", 12.5),
            ("fr_FR", "en_US", "\u{2212}12.5", -12.5)
        ])
        func `double input accepts the keyboard decimal separator`(localeIdentifier: String, keyboardIdentifier: String, text: String, expected: Double) {
            let locale = Locale(identifier: localeIdentifier)
            let keyboard = Locale(identifier: keyboardIdentifier)

            #expect(InputNumber.parseDecimal(text, locale: locale, keyboardLocale: keyboard) == expected)
            #expect(InputNumber.acceptsDecimalText(text, locale: locale, keyboardLocale: keyboard))
        }

        @Test func `double input still rejects a second separator with a keyboard locale`() {
            let locale = Locale(identifier: "en_US")
            let keyboard = Locale(identifier: "fr_FR")

            #expect(InputNumber.parseDecimal("1.2,5", locale: locale, keyboardLocale: keyboard) == nil)
            #expect(InputNumber.parseDecimal("abc", locale: locale, keyboardLocale: keyboard) == nil)
        }

        @Test(arguments: [
            ("en_US", 1e16, "10000000000000000"),
            ("fr_FR", 1e16, "10000000000000000"),
            ("en_US", 1_234_567.5, "1234567.5"),
            ("fr_FR", 1_234_567.5, "1234567,5"),
            ("en_US", -12.5, "-12.5"),
            ("en_US", 0, "0"),
            ("fr_FR", 0, "0")
        ])
        func `double input formats values in the given locale without exponent or grouping`(localeIdentifier: String, value: Double, expected: String) {
            #expect(InputNumber.formatDecimal(value, locale: Locale(identifier: localeIdentifier)) == expected)
        }

        @Test(arguments: ["en_US", "fr_FR"])
        func `double input formatted values parse back to the same value`(localeIdentifier: String) {
            let locale = Locale(identifier: localeIdentifier)

            for value in [0, 12.5, -3.25, 1e16, 123_456_789.125] {
                #expect(InputNumber.parseDecimal(InputNumber.formatDecimal(value, locale: locale), locale: locale) == value)
            }
        }

        #if canImport(UIKit) && !os(watchOS)
            @Test func `double input defaults to the keyboard with a minus key`() {
                #expect(InputNumber("Amount", value: .constant(0)).keyboardType == .numbersAndPunctuation)
                #expect(InputNumber(value: .constant(0), placeholder: "Amount").keyboardType == .numbersAndPunctuation)
                #expect(InputNumber("Amount", value: .constant(0), keyboardType: .decimalPad).keyboardType == .decimalPad)
            }

            @Test func `double input displays a stored zero`() {
                let input = InputNumber("Amount", value: .constant(0))

                #expect(input.textValue == "0")
            }

            @Test func `double input with placeholder zero display leaves a stored zero empty`() {
                let input = InputNumber("Amount", value: .constant(0), zeroDisplay: .placeholder)

                #expect(input.textValue.isEmpty)
            }

            @Test(arguments: [
                (0, InputNumber.ZeroDisplay.number, "0"),
                (0, InputNumber.ZeroDisplay.placeholder, ""),
                (-0.0, InputNumber.ZeroDisplay.placeholder, ""),
                (12.5, InputNumber.ZeroDisplay.placeholder, "12.5")
            ])
            func `double input display text follows the zero display`(value: Double, zeroDisplay: InputNumber.ZeroDisplay, expected: String) {
                #expect(InputNumber.decimalText(for: value, zeroDisplay: zeroDisplay, locale: Locale(identifier: "en_US")) == expected)
            }
        #endif

        @Test func `input number displays a bound value longer than the digit limit in full`() {
            let input = InputNumber(value: .constant(123_456), maxIntegerDigits: 4)

            #expect(input.textValue == "123456")
            #expect(input.formattedText(for: -123_456) == "-123456")
            #expect(input.parseInput(input.formattedText(for: 123_456)) == 123_456)
            #expect(input.formattedText(for: Int64.max) == "9223372036854775807")
            #expect(!input.isValidInput(text: "12345"))
        }

        @Test func `input number clamps a non-positive digit limit to one digit`() {
            let input = InputNumber(value: .constant(nil), maxIntegerDigits: 0)

            #expect(input.maxIntegerDigits == 1)
            #expect(input.isValidInput(text: "7"))
            #expect(!input.isValidInput(text: "12"))
            _ = input.body
        }

        @Test func `input number clamps large digit limits so values fit in Int64`() {
            let input = InputNumber(value: .constant(nil), maxIntegerDigits: 25)

            #expect(input.maxIntegerDigits == 18)
            #expect(input.isValidInput(text: "-999999999999999999"))
            #expect(!input.isValidInput(text: "9999999999999999999"))
            #expect(input.parseInput("-999999999999999999") == -999_999_999_999_999_999)
        }

        @Test func `input decimal clamps a negative fraction limit to zero digits`() {
            let input = InputDecimal(value: .constant(nil), maxFractionDigits: -1)

            #expect(input.maxFractionDigits == 0)
            #expect(input.isValidInput(text: "12", locale: english))
            #expect(!input.isValidInput(text: "12.5", locale: english))
            _ = input.body
        }

        @Test func `number formatter uses posix separator and integer limit`() {
            let formatter = InputNumber.numberFormatter(maxIntegerDigits: 3)

            #expect(formatter.locale == .posix)
            #expect(formatter.decimalSeparator == ".")
            #expect(formatter.maximumIntegerDigits == 3)
            #expect(formatter.maximumFractionDigits == 0)
        }
    }

#endif
