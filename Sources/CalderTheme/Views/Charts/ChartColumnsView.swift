#if canImport(SwiftUI)
    import SwiftUI

    /// Draws a chart with vertical bars using the most readable labels that fit without overlapping.
    ///
    /// Text grows up to the `xxLarge` Dynamic Type size, so that the plot keeps enough room.
    struct ChartColumnsView<Content: View>: View {
        /// The space around the labels and titles of the axes.
        private static var axisSpacing: CGFloat { 6 }
        /// The space between the texts of neighbouring columns. Turned names need none, because a line of
        /// text already has space above and below its letters.
        private static var columnSpacing: CGFloat { 4 }

        /// The names of the chart's categories.
        let categories: ChartCategoryNames
        /// The values shown above the bars.
        let values: [String]
        /// The widest label of each value axis.
        let axisLabels: [String]
        /// The number of titles beside the value axes, which are turned by 90 degrees.
        let axisTitleCount: Int
        /// The number of marks on a value axis.
        let markCount: Int
        /// Whether the chart has a legend.
        let showsLegend: Bool
        /// Draws the chart with the given labels.
        @ViewBuilder let chart: (ChartColumnLabels) -> Content

        var body: some View {
            ViewThatFits {
                ForEach(ChartColumnLabels.all.filter { $0.placement != .words || categories.canStackWords }, id: \.self) { labels in
                    ChartFittingLayout(axis: .horizontal, count: categories.all.count) {
                        chart(labels)
                        ZStack {
                            axes
                            if labels.needsMinimumHeight {
                                minimumHeight(of: labels)
                            }
                        }
                        .hidden()
                        samples(of: labels).hidden()
                    }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }

        /// A view as wide as the value axes and their titles.
        private var axes: some View {
            HStack(spacing: Self.axisSpacing) {
                ForEach(Array(axisLabels.enumerated()), id: \.offset) { _, label in
                    Text(verbatim: label)
                        .padding(.trailing, Self.axisSpacing)
                }
                ForEach(0 ..< axisTitleCount, id: \.self) { _ in
                    ChartQuarterTurn {
                        Text(verbatim: "0")
                    }
                }
            }
            .font(.caption)
            .frame(height: 0)
        }

        /// A view as high as a chart whose names are turned, with a plot in which the marks of the value
        /// axis don't overlap. The extra lines are the title, the label of the category axis, and the legend.
        private func minimumHeight(of labels: ChartColumnLabels) -> some View {
            VStack(spacing: 0) {
                ForEach(0 ..< markCount + (showsLegend ? 3 : 2), id: \.self) { _ in
                    Text(verbatim: "0")
                }
                ZStack {
                    ForEach(categories.all, id: \.self) { category in
                        ChartQuarterTurn {
                            labels.name(category, in: categories)
                        }
                    }
                }
            }
            .font(.caption)
            .padding(.vertical, Self.axisSpacing * 4)
            .frame(width: 0)
        }

        /// Views as wide as what each column shows.
        @ViewBuilder
        private func samples(of labels: ChartColumnLabels) -> some View {
            if labels.placement == .rotated {
                ChartQuarterTurn {
                    labels.name("0", in: categories)
                }
            } else {
                ForEach(categories.all, id: \.self) { category in
                    labels.name(category, in: categories)
                        .padding(.trailing, Self.columnSpacing)
                }
            }
            if labels.showsValues {
                ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                    Text(verbatim: value)
                        .font(.caption)
                        .padding(.trailing, Self.columnSpacing)
                }
            }
        }
    }

#endif
