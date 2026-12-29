#if canImport(SwiftUI)
    import Foundation

    extension FormatStyle where Self == FloatingPointFormatStyle<Double>.Percent {
        /// The style of every percentage that charts and percentage widgets show or speak: up to two
        /// fraction digits, such as "50%" and "33.33%" in English.
        /// - Parameter locale: The locale used to format the percentage.
        /// - Returns: The format style.
        static func chartPercent(locale: Locale) -> Self {
            .percent.precision(.fractionLength(0 ... 2)).locale(locale)
        }
    }

#endif
