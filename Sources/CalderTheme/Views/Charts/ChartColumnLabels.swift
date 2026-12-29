#if canImport(SwiftUI)
    import Charts
    import SwiftUI

    /// How a chart with vertical bars labels its columns.
    struct ChartColumnLabels: Hashable {
        /// How the names of the categories are placed below the bars.
        enum Placement {
            /// On one line.
            case line
            /// With one word per line.
            case words
            /// Turned by 90 degrees.
            case rotated
        }

        /// The size of the names.
        enum Size {
            /// The size of the other texts of the chart.
            case regular
            /// The smallest Dynamic Type size, for names that don't fit in the regular size.
            case reduced
            /// A small, fixed size, for more bars than readable text has room for.
            case tiny
        }

        /// How the names are placed.
        let placement: Placement
        /// The size of the names.
        var size = Size.regular
        /// Whether each bar shows its value.
        let showsValues: Bool

        /// The ways to label the columns, from the most to the least readable.
        static let all: [ChartColumnLabels] = [
            .init(placement: .line, showsValues: true),
            .init(placement: .words, showsValues: true),
            .init(placement: .line, showsValues: false),
            .init(placement: .words, showsValues: false),
            .init(placement: .rotated, showsValues: true),
            .init(placement: .rotated, showsValues: false),
            .init(placement: .line, size: .reduced, showsValues: true),
            .init(placement: .words, size: .reduced, showsValues: true),
            .init(placement: .rotated, size: .reduced, showsValues: true),
            .init(placement: .rotated, size: .reduced, showsValues: false),
            .init(placement: .rotated, size: .tiny, showsValues: false)
        ]

        /// Whether to use these labels only when they leave enough height for the plot.
        ///
        /// Turned names in the reduced size are the last resort of a low chart, so they don't depend on its height.
        var needsMinimumHeight: Bool {
            placement == .rotated && size == .regular
        }

        /// The category axis of the chart, with each name centred under its bar.
        /// - Parameters:
        ///   - categories: The names of the chart's categories.
        ///   - color: The colour of the names.
        /// - Returns: The axis.
        func axis(_ categories: ChartCategoryNames, color: Color) -> some AxisContent {
            AxisMarks { value in
                AxisValueLabel(orientation: placement == .rotated ? .vertical : .horizontal) {
                    if let category = value.as(String.self) {
                        name(category, in: categories)
                            .foregroundStyle(color)
                    }
                }
            }
        }

        /// The label of a category, before Swift Charts turns it.
        func name(_ category: String, in categories: ChartCategoryNames) -> some View {
            let text = switch placement {
                case .line: category
                case .words: categories.stacked(category)
                case .rotated: categories.short(category)
            }
            return Text(verbatim: text)
                .font(size == .tiny ? .system(size: 7) : .caption)
                .multilineTextAlignment(.center)
                .dynamicTypeSize(...(size == .regular ? DynamicTypeSize.accessibility5 : .xSmall))
        }
    }

#endif
