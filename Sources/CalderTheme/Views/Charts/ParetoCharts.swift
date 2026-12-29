#if canImport(SwiftUI)
    import Accessibility
    import CalderUIKit
    import Charts
    import Foundation
    import SwiftUI

    /// A SwiftUI view representing a Pareto chart,
    /// which consists of a bar chart for absolute values and a line chart for cumulative percentages.
    public struct ParetoChart: View {

        /// The current theme, injected via Environment.
        @Environment(\.theme) var theme

        /// The text size, used to leave out the legend at accessibility sizes.
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize

        /// Represents a raw data point before processing for the Pareto chart.
        public struct RawDataPoint {
            /// The category name (X-axis).
            var name: String
            /// The absolute value associated with the category (left Y-axis), never negative.
            var value: Int

            /// Creates a category and its absolute value for a Pareto chart.
            ///
            /// A Pareto chart plots shares of a total, so negative values are clamped to zero.
            /// Points that share a name are merged into one category with the sum of their values.
            /// - Parameters:
            ///   - name: The category label.
            ///   - value: The absolute value for the category. Negative values are treated as zero.
            public init(name: String, value: Int) {
                self.name = name
                self.value = max(0, value)
            }
        }

        /// Represents a processed data point with cumulative percentage for the Pareto chart.
        struct DataPoint: Identifiable {
            /// The rank of the category in the sorted data.
            var id: Int
            /// The category name (X-axis).
            var name: String
            /// The absolute value associated with the category (left Y-axis).
            var value: Int
            /// The cumulative share of the total, from `0` to `1`, shown as a percentage (right Y-axis).
            var share: Double
        }

        /// The requested number of intervals on each Y-axis. The marks are evenly spaced, so an axis can have
        /// more intervals when its range doesn't divide evenly. Values below one use one interval.
        public var nbMarks: Int

        private var titleText: LocalizableText
        private var xAxisLabelText: LocalizableText
        private var leftYAxisTitleText: LocalizableText
        private var rightYAxisTitleText: LocalizableText

        /// The title of the chart.
        ///
        /// A title created from a `LocalizedStringResource` is resolved for the current locale.
        /// Assigning a string replaces it with a title displayed unchanged.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``titleResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use titleResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var title: String {
            get { titleText.resolved }
            set { titleText = .verbatim(newValue) }
        }

        /// The title as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A title created
        /// from a `String` resolves to that string unchanged in every locale. Assigning a resource replaces it.
        public var titleResource: LocalizedStringResource {
            get { titleText.resource }
            set { titleText = .localized(newValue) }
        }

        /// The label for the X-axis.
        ///
        /// A label created from a `LocalizedStringResource` is resolved for the current locale.
        /// Assigning a string replaces it with a label displayed unchanged.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``xAxisLabelResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use xAxisLabelResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var xAxisLabel: String {
            get { xAxisLabelText.resolved }
            set { xAxisLabelText = .verbatim(newValue) }
        }

        /// The label as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A label created
        /// from a `String` resolves to that string unchanged in every locale. Assigning a resource replaces it.
        public var xAxisLabelResource: LocalizedStringResource {
            get { xAxisLabelText.resource }
            set { xAxisLabelText = .localized(newValue) }
        }

        /// The label for the left Y-axis (value count).
        ///
        /// A label created from a `LocalizedStringResource` is resolved for the current locale.
        /// Assigning a string replaces it with a label displayed unchanged.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``leftYAxisTitleResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use leftYAxisTitleResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var leftYAxisTitle: String {
            get { leftYAxisTitleText.resolved }
            set { leftYAxisTitleText = .verbatim(newValue) }
        }

        /// The title as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A title created
        /// from a `String` resolves to that string unchanged in every locale. Assigning a resource replaces it.
        public var leftYAxisTitleResource: LocalizedStringResource {
            get { leftYAxisTitleText.resource }
            set { leftYAxisTitleText = .localized(newValue) }
        }

        /// The label for the right Y-axis (cumulative percentage).
        ///
        /// A label created from a `LocalizedStringResource` is resolved for the current locale.
        /// Assigning a string replaces it with a label displayed unchanged.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``rightYAxisTitleResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use rightYAxisTitleResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var rightYAxisTitle: String {
            get { rightYAxisTitleText.resolved }
            set { rightYAxisTitleText = .verbatim(newValue) }
        }

        /// The title as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A title created
        /// from a `String` resolves to that string unchanged in every locale. Assigning a resource replaces it.
        public var rightYAxisTitleResource: LocalizedStringResource {
            get { rightYAxisTitleText.resource }
            set { rightYAxisTitleText = .localized(newValue) }
        }

        /// The locale used to format bar values and the percentage axis.
        @Environment(\.locale) private var locale

        /// The maximum value for scaling the left Y-axis.
        ///
        /// Changing it scales the bars only: the top of the right Y-axis is always 100%.
        public var maxValue: Int

        /// The processed data points, including cumulative percentages.
        private var dataPoints: [DataPoint]

        /// The state shown instead of the chart when there are no data points, or `nil` for the default.
        private let emptyState: GenericState?

        /// Initializes the Pareto chart with given raw data points.
        ///
        /// The points are plotted in descending order of value, as a Pareto chart requires.
        /// Points that share a name are merged into one category with the sum of their values, and categories
        /// with equal values keep their input order.
        /// Bar values and the percentage axis are formatted for the environment's locale.
        /// The chart provides an Audio Graphs descriptor, and VoiceOver reads each category once,
        /// with its value and its cumulative percentage.
        /// - Parameters:
        ///   - title: The title of the chart, displayed unchanged.
        ///   - nbMarks: The requested number of intervals on each Y-axis. Defaults to 5.
        ///   - xAxisLabel: The label for the X-axis, displayed unchanged.
        ///   - leftYAxisTitle: The label for the left Y-axis, displayed unchanged.
        ///   - rightYAxisTitle: The label for the right Y-axis, displayed unchanged.
        ///   - points: An array of `RawDataPoint` to process and display, in any order.
        ///   - emptyState: The state shown instead of the chart when there are no data points. Defaults to
        ///     `nil`, which shows `GenericState.empty` with a localized "No data" message.
        public init(
            title: String,
            nbMarks: Int = 5,
            xAxisLabel: String,
            leftYAxisTitle: String,
            rightYAxisTitle: String,
            points: [RawDataPoint],
            emptyState: GenericState? = nil
        ) {
            self.init(
                titleText: .verbatim(title),
                nbMarks: nbMarks,
                xAxisLabelText: .verbatim(xAxisLabel),
                leftYAxisTitleText: .verbatim(leftYAxisTitle),
                rightYAxisTitleText: .verbatim(rightYAxisTitle),
                points: points,
                emptyState: emptyState
            )
        }

        /// Initializes the Pareto chart with localized labels.
        ///
        /// SwiftUI looks up each label in its bundle and table using the environment's locale.
        /// The points are plotted in descending order of value, as a Pareto chart requires.
        /// Points that share a name are merged into one category with the sum of their values, and categories
        /// with equal values keep their input order.
        /// Bar values and the percentage axis are formatted for the environment's locale.
        /// The chart provides an Audio Graphs descriptor, and VoiceOver reads each category once,
        /// with its value and its cumulative percentage.
        /// - Parameters:
        ///   - title: The localized title of the chart.
        ///   - nbMarks: The requested number of intervals on each Y-axis. Defaults to 5.
        ///   - xAxisLabel: The localized label for the X-axis.
        ///   - leftYAxisTitle: The localized label for the left Y-axis.
        ///   - rightYAxisTitle: The localized label for the right Y-axis.
        ///   - points: An array of `RawDataPoint` to process and display, in any order.
        ///   - emptyState: The state shown instead of the chart when there are no data points. Defaults to
        ///     `nil`, which shows `GenericState.empty` with a localized "No data" message.
        public init(
            title: LocalizedStringResource,
            nbMarks: Int = 5,
            xAxisLabel: LocalizedStringResource,
            leftYAxisTitle: LocalizedStringResource,
            rightYAxisTitle: LocalizedStringResource,
            points: [RawDataPoint],
            emptyState: GenericState? = nil
        ) {
            self.init(
                titleText: .localized(title),
                nbMarks: nbMarks,
                xAxisLabelText: .localized(xAxisLabel),
                leftYAxisTitleText: .localized(leftYAxisTitle),
                rightYAxisTitleText: .localized(rightYAxisTitle),
                points: points,
                emptyState: emptyState
            )
        }

        private init(
            titleText: LocalizableText,
            nbMarks: Int,
            xAxisLabelText: LocalizableText,
            leftYAxisTitleText: LocalizableText,
            rightYAxisTitleText: LocalizableText,
            points: [RawDataPoint],
            emptyState: GenericState?
        ) {
            self.emptyState = emptyState
            self.titleText = titleText
            self.nbMarks = nbMarks
            self.xAxisLabelText = xAxisLabelText
            self.leftYAxisTitleText = leftYAxisTitleText
            self.rightYAxisTitleText = rightYAxisTitleText
            maxValue = points.maxValue
            dataPoints = points.computedPoints
        }

        /// The content and behavior of the view: the chart, or the empty state when there are no data points.
        public var body: some View {
            GenericStateView(state: displayedState(locale: locale)) {
                chartContent
            }
        }

        /// The state the view displays: `.displaying` when there are data points, and otherwise the
        /// custom empty state or an `.empty` state with a localized "No data" message.
        /// - Parameter locale: The locale used to look up the default message.
        /// - Returns: The state passed to `GenericStateView`.
        func displayedState(locale: Locale) -> GenericState {
            ChartEmptyState.state(emptyState, isEmpty: dataPoints.isEmpty, locale: locale)
        }

        /// The chart drawn when there are data points.
        private var chartContent: some View {
            let categories = ChartCategoryNames(dataPoints.map(\.name))
            let titles = [leftYAxisTitleText, rightYAxisTitleText].map { ChartDescriptor.string($0, locale: locale) }
            return ChartColumnsView(
                categories: categories,
                values: dataPoints.map { $0.value.formatted(.number.locale(locale)) },
                axisLabels: [widestMark, percentValue(for: Double(axisMaximum), locale: locale)],
                axisTitleCount: titles.count { !$0.isEmpty },
                markCount: markValues().count,
                showsLegend: showsLegend(for: categories)
            ) { labels in
                chart(labels, categories: categories)
            }
            .padding(.spacingLarge)
        }

        /// Whether the legend is shown: it would take most of the height at accessibility text sizes, and
        /// can't tell bars apart when its colours repeat. The names are on the category axis in any case.
        private func showsLegend(for categories: ChartCategoryNames) -> Bool {
            !dynamicTypeSize.isAccessibilitySize && categories.haveDistinctColors
        }

        /// The widest of the numbers shown beside the left axis.
        private var widestMark: String {
            markValues().map { $0.formatted(.number.locale(locale)) }.max { $0.count < $1.count } ?? ""
        }

        /// The chart with the given column labels.
        private func chart(_ labels: ChartColumnLabels, categories: ChartCategoryNames) -> some View {
            VStack(alignment: .leading, spacing: .spacingMedium) {
                Chart {
                    // Bar Chart for Absolute Values
                    ForEach(dataPoints) { data in
                        BarMark(
                            x: .value(xAxisLabelText.text, data.name),
                            y: .value(leftYAxisTitleText.text, data.value)
                        )
                        .annotation(position: .top) {
                            if labels.showsValues {
                                Text(data.value, format: .number)
                                    .font(.caption)
                                    .foregroundStyle(theme.text3)
                            }
                        }
                        .foregroundStyle(by: .value(xAxisLabelText.text, data.name))
                        .accessibilityLabel(Text(verbatim: data.name))
                        .accessibilityValue(Text(verbatim: accessibilityValue(of: data, locale: locale)))
                    }

                    // Line Chart for Cumulative Percentage
                    ForEach(dataPoints) { data in
                        LineMark(
                            x: .value(xAxisLabelText.text, data.name),
                            y: .value(rightYAxisTitleText.text, data.share * Double(axisMaximum))
                        )
                        .lineStyle(StrokeStyle(lineWidth: 2))
                        .foregroundStyle(theme.error)
                        .interpolationMethod(.linear)
                        .accessibilityHidden(true)
                    }

                    // Circle Markers on Line Chart
                    ForEach(dataPoints) { data in
                        PointMark(
                            x: .value(xAxisLabelText.text, data.name),
                            y: .value(rightYAxisTitleText.text, data.share * Double(axisMaximum))
                        )
                        .foregroundStyle(theme.error)
                        .symbol {
                            Rectangle()
                                .fill(theme.error)
                                .frame(width: 10, height: 10)
                        }
                        .accessibilityHidden(true)
                    }
                }
                .chartVerticalAxisLabel(leftYAxisTitleText, color: theme.text3, locale: locale)
                .chartVerticalAxisLabel(rightYAxisTitleText, position: .trailing, color: theme.text3, locale: locale)
                .chartHorizontalAxisLabel(xAxisLabelText, color: theme.text3, locale: locale)
                .chartXAxisLabel(position: .top, alignment: .center, spacing: .spacingLarge) {
                    titleText.text
                        .font(.subheadline)
                        .foregroundStyle(theme.text3)
                }
                .chartXAxis {
                    labels.axis(categories, color: theme.text3)
                }
                .chartYAxis {

                    // Left Y-Axis Markings
                    AxisMarks(
                        position: .leading,
                        values: markValues()
                    ) {
                        AxisValueLabel()
                            .font(.caption)
                            .foregroundStyle(theme.text3)
                        AxisTick()
                            .foregroundStyle(theme.background3.opacity(0.25))
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                            .foregroundStyle(theme.background3.opacity(0.25))
                    }

                    // Right Y-Axis Markings (Percentage Scale)
                    AxisMarks(
                        position: .trailing,
                        values: percentMarkValues
                    ) { value in
                        AxisValueLabel(percentValue(for: value.as(Double.self) ?? 0, locale: locale))
                            .font(.caption)
                            .foregroundStyle(theme.text3)
                        AxisTick()
                            .foregroundStyle(theme.background3.opacity(0.25))
                    }
                }
                .accessibilityChartDescriptor(chartDescriptor(locale: locale))
            }
            .chartYScale(domain: 0 ... axisMaximum)
            .chartLegend(showsLegend(for: categories) ? .visible : .hidden)
            .chartLegend(position: .bottom, alignment: .center, spacing: .spacingSmall)
        }

        /// The value VoiceOver reads for a category: its count and its cumulative percentage.
        /// - Parameters:
        ///   - point: The category.
        ///   - locale: The locale used to format the values.
        /// - Returns: The localised values, such as "330, 45.45%".
        private func accessibilityValue(of point: DataPoint, locale: Locale) -> String {
            [point.value.formatted(.number.locale(locale)), point.share.formatted(.chartPercent(locale: locale))]
                .formatted(.list(type: .and, width: .narrow).locale(locale))
        }

        /// Computes evenly spaced Y-axis values for the left axis.
        /// - Returns: An array of `Int` values representing axis marks.
        func markValues() -> [Int] {
            ChartAxis.marks(in: 0 ... max(0, maxValue), intervals: nbMarks)
        }

        /// The top of the Y-axes: the left axis reads it as ``maxValue`` and the right axis as 100%.
        private var axisMaximum: Int {
            max(1, maxValue)
        }

        /// The positions of evenly spaced percentages on the right axis, from 0% to 100%.
        private var percentMarkValues: [Double] {
            ChartAxis.marks(in: 0 ... 100, intervals: nbMarks).map { Double($0) / 100 * Double(axisMaximum) }
        }

        /// The Audio Graphs description of the chart: one bar per category in plotted order, with the
        /// values on the left Y-axis. Each point's cumulative share is an additional value, described
        /// as a percentage on an axis titled with the right Y-axis title.
        /// - Parameter locale: The locale used to resolve localized labels and format values.
        /// - Returns: The chart's descriptor.
        func chartDescriptor(locale: Locale) -> ChartDescriptor {
            let title = ChartDescriptor.string(titleText, locale: locale)
            let xAxisTitle = ChartDescriptor.string(xAxisLabelText, locale: locale)
            let valueTitle = ChartDescriptor.string(leftYAxisTitleText, locale: locale)
            let shareTitle = ChartDescriptor.string(rightYAxisTitleText, locale: locale)
            let points = dataPoints.map { (name: $0.name, value: Double($0.value), share: $0.share) }
            let range = 0 ... Double(axisMaximum)
            let gridlines = markValues().map(Double.init)
            return ChartDescriptor {
                AXChartDescriptor(
                    title: title,
                    xAxis: AXCategoricalDataAxisDescriptor(title: xAxisTitle, categoryOrder: ChartDescriptor.categories(points.map(\.name))),
                    yAxis: AXNumericDataAxisDescriptor(
                        title: valueTitle,
                        range: range,
                        gridlinePositions: gridlines,
                        valueDescriptionProvider: ChartDescriptor.numberDescription(locale: locale)
                    ),
                    additionalAxes: [
                        AXNumericDataAxisDescriptor(title: shareTitle, range: 0 ... 1, gridlinePositions: []) { share in
                            share.formatted(.chartPercent(locale: locale))
                        }
                    ],
                    series: [
                        AXDataSeriesDescriptor(
                            name: valueTitle,
                            isContinuous: false,
                            dataPoints: points.map { AXDataPoint(x: $0.name, y: $0.value, additionalValues: [.number($0.share)]) }
                        )
                    ]
                )
            }
        }

        /// Converts a Y-axis value to a formatted percentage string for the right axis.
        /// - Parameters:
        ///   - value: The value of the axis mark.
        ///   - locale: The locale used to format the percentage.
        /// - Returns: A string representing the percentage.
        func percentValue(for value: Double, locale: Locale) -> String {
            (value / Double(axisMaximum)).formatted(.chartPercent(locale: locale))
        }
    }

    extension [ParetoChart.RawDataPoint] {
        /// Calculates the maximum value for Y-axis scaling, rounded up proportionally to the data.
        var maxValue: Int {
            ChartAxis.domain(ofStacked: map { (name: $0.name, value: $0.value) }).upperBound
        }

        /// Merges the points by name, sorts them by descending value, and computes their cumulative share.
        ///
        /// The shares are computed in floating point, so that a total above `Int.max` doesn't overflow.
        var computedPoints: [ParetoChart.DataPoint] {
            let sums = Dictionary(map { ($0.name, Double($0.value)) }, uniquingKeysWith: +)
            let values = Dictionary(map { ($0.name, $0.value) }, uniquingKeysWith: ChartAxis.saturatedSum)
            let categories = ChartDescriptor.categories(map(\.name))
                .map { (name: $0, value: values[$0] ?? 0, sum: sums[$0] ?? 0) }
                .sorted { ($0.value, $0.sum) > ($1.value, $1.sum) }
            let total = categories.map(\.sum).reduce(0, +)
            var cumulativeSum = 0.0
            return categories.enumerated().map { index, category in
                cumulativeSum += category.sum
                return .init(id: index, name: category.name, value: category.value, share: total == 0 ? 0 : cumulativeSum / total)
            }
        }
    }

#endif

#if canImport(SwiftUI)
    import SwiftUI

    #if DEBUG
        import SnapshotPreviews

        @MainActor enum ParetoChartPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device

            static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("default") {
                    chart
                }

                PreviewSnapshot("accessibility5") {
                    chart.dynamicTypeSize(.accessibility5)
                }
            }

            private static var chart: some View {
                ParetoChart(
                    title: "Downtime Reason Analysis",
                    nbMarks: 4,
                    xAxisLabel: "Category",
                    leftYAxisTitle: "Occurrences",
                    rightYAxisTitle: "Cumulative (%)",
                    points: [
                        ParetoChart.RawDataPoint(name: "Equipment", value: 330),
                        ParetoChart.RawDataPoint(name: "Ingredient Shortage", value: 213),
                        ParetoChart.RawDataPoint(name: "Maintenance", value: 122),
                        ParetoChart.RawDataPoint(name: "Changeover", value: 30),
                        ParetoChart.RawDataPoint(name: "Quality Control", value: 21),
                        ParetoChart.RawDataPoint(name: "Other", value: 10)
                    ]
                )
            }
        }
    #endif
#endif
