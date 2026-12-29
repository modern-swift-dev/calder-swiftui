#if canImport(SwiftUI)
    import Charts
    import SwiftUI

    /// Where a chart with horizontal bars draws the names of its categories.
    enum ChartRowLabels: CaseIterable {
        /// Above each bar.
        case above
        /// Beside each bar, where they take width from the plot.
        case beside
        /// Beside each bar in a small, fixed size, for more bars than readable text has room for.
        case smallBeside

        /// The font of the names.
        var font: Font {
            self == .smallBeside ? .system(size: 7) : .caption
        }

        /// The height a row needs to show its name without covering a bar or another name.
        /// - Parameter lineHeight: The height of a line of text.
        /// - Returns: The height of the row.
        func minimumRowHeight(lineHeight: CGFloat) -> CGFloat {
            switch self {
                case .above: lineHeight * 2.5
                case .beside: lineHeight
                case .smallBeside: 0
            }
        }

        /// The category axis of the chart.
        /// - Parameters:
        ///   - rowHeight: The height of each row, in which a name beside a bar is centred.
        ///   - categories: The names of the chart's categories.
        /// - Returns: The axis.
        @AxisContentBuilder
        func axis(_ categories: ChartCategoryNames, rowHeight: CGFloat) -> some AxisContent {
            if self == .above {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel(anchor: .topLeading, verticalSpacing: 2) {
                        label(value.as(String.self) ?? "")
                    }
                }
            } else {
                AxisMarks(preset: .aligned, position: .leading) { value in
                    AxisValueLabel(anchor: .topTrailing, verticalSpacing: 0) {
                        label(categories.short(value.as(String.self) ?? ""))
                            .frame(height: rowHeight)
                    }
                }
            }
        }

        private func label(_ name: String) -> some View {
            Text(verbatim: name)
                .font(font)
        }
    }

#endif
