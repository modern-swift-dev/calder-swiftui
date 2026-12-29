#if canImport(SwiftUI)
    import Charts
    import SwiftUI

    extension View {
        /// Draws the label of the chart's horizontal axis below the chart, unless the label is empty.
        /// - Parameters:
        ///   - label: The label of the axis.
        ///   - color: The colour of the label.
        ///   - locale: The locale used to look up a localized label.
        /// - Returns: The chart with its label, or unchanged when the label is empty in `locale`.
        @ViewBuilder
        func chartHorizontalAxisLabel(_ label: LocalizableText, color: Color, locale: Locale) -> some View {
            if ChartDescriptor.string(label, locale: locale).isEmpty {
                self
            } else {
                chartXAxisLabel(position: .bottom, alignment: .center) {
                    label.text
                        .font(.caption)
                        .foregroundStyle(color)
                }
            }
        }

        /// Draws the label of the chart's vertical axis beside the chart, unless the label is empty.
        /// - Parameters:
        ///   - label: The label of the axis.
        ///   - position: The side of the chart that shows the axis.
        ///   - color: The colour of the label.
        ///   - locale: The locale used to look up a localized label.
        /// - Returns: The chart with its label, or unchanged when the label is empty in `locale`.
        @ViewBuilder
        func chartVerticalAxisLabel(
            _ label: LocalizableText,
            position: AnnotationPosition = .leading,
            color: Color,
            locale: Locale
        ) -> some View {
            if ChartDescriptor.string(label, locale: locale).isEmpty {
                self
            } else {
                chartYAxisLabel(position: position) {
                    label.text
                        .font(.caption)
                        .foregroundStyle(color)
                }
            }
        }
    }

#endif
