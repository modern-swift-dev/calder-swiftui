#if canImport(SwiftUI)
    import SwiftUI

    /// Draws a chart with horizontal bars, with the names above the bars when the rows are high enough
    /// and beside them otherwise.
    struct ChartRowsView<Content: View>: View {
        /// The number of categories.
        let count: Int
        /// Whether the value axis has a title.
        let hasAxisTitle: Bool
        /// Draws the chart with the given labels, in rows of about the given height.
        @ViewBuilder let chart: (ChartRowLabels, CGFloat) -> Content

        /// The space around the labels and the title of the value axis.
        private static var axisSpacing: CGFloat { 12 }

        #if os(tvOS)
            @ScaledMetric(relativeTo: .caption) private var lineHeight: CGFloat = 30
        #else
            @ScaledMetric(relativeTo: .caption) private var lineHeight: CGFloat = 15
        #endif

        var body: some View {
            ViewThatFits(in: .vertical) {
                ForEach(ChartRowLabels.allCases, id: \.self) { labels in
                    ChartFittingLayout(axis: .vertical, count: count) {
                        GeometryReader { geometry in
                            chart(labels, max(0, geometry.size.height - axisHeight) / CGFloat(count))
                        }
                        Color.clear.frame(width: 1, height: axisHeight)
                        Color.clear.frame(width: 1, height: labels.minimumRowHeight(lineHeight: lineHeight))
                    }
                }
            }
        }

        /// The height of the value axis below the plot.
        private var axisHeight: CGFloat {
            lineHeight * (hasAxisTitle ? 2 : 1) + Self.axisSpacing
        }
    }

#endif
