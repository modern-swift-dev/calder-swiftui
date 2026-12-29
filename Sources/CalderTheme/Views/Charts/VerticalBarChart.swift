#if canImport(SwiftUI)
    import Accessibility
    import CalderUIKit
    import Charts
    import Foundation
    import SwiftUI

    /// A SwiftUI view representing a vertical bar chart.
    public struct VerticalBarChart: View {

        /// The current theme, injected via Environment.
        @Environment(\.theme) var theme

        /// The locale used to describe the chart's values to Audio Graphs.
        @Environment(\.locale) private var locale

        /// The text size, used to leave out the legend at accessibility sizes.
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize

        /// Represents a data point for the vertical bar chart.
        public struct DataPoint {
            /// The category name for the bar (X-axis).
            let name: String
            /// The value associated with the category (Y-axis).
            let value: Int

            /// Initializes a `DataPoint` with a name and value.
            /// - Parameters:
            ///   - name: The category name.
            ///   - value: The numerical value.
            public init(name: String, value: Int) {
                self.name = name
                self.value = value
            }
        }

        /// The requested number of intervals on the Y-axis. The marks are evenly spaced, so the axis can have
        /// more intervals when the range doesn't divide evenly. Values below one use one interval.
        public var nbMarks: Int

        private var titleText: LocalizableText
        private var xAxisLabelText: LocalizableText
        private var yAxisTitleText: LocalizableText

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

        /// The label for the Y-axis (value count).
        ///
        /// A label created from a `LocalizedStringResource` is resolved for the current locale.
        /// Assigning a string replaces it with a label displayed unchanged.
        ///
        /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
        ///   differ from the locale the view renders in. Use ``yAxisTitleResource``.
        @available(
            *,
            deprecated,
            message: "Resolves with the process locale, which can differ from the rendered text. Use yAxisTitleResource: set its locale to the one you need and resolve it with String(localized:)."
        )
        public var yAxisTitle: String {
            get { yAxisTitleText.resolved }
            set { yAxisTitleText = .verbatim(newValue) }
        }

        /// The title as a localized string resource.
        ///
        /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A title created
        /// from a `String` resolves to that string unchanged in every locale. Assigning a resource replaces it.
        public var yAxisTitleResource: LocalizedStringResource {
            get { yAxisTitleText.resource }
            set { yAxisTitleText = .localized(newValue) }
        }

        /// The maximum value for scaling the Y-axis.
        ///
        /// It starts as the highest bar, rounded up proportionally to the data. Points that share a name
        /// are stacked, so they count as one bar.
        public var maxValue: Int

        /// The minimum value for scaling the Y-axis: `0`, or the lowest bar rounded down
        /// to the next multiple of its own order of magnitude.
        let minValue: Int

        /// The Y-axis domain, from ``minValue`` to ``maxValue``, which always includes zero and is never empty.
        var yDomain: ClosedRange<Int> {
            minValue ... max(minValue == 0 ? 1 : 0, maxValue)
        }

        /// The data points to be displayed in the chart.
        private var dataPoints: [DataPoint]

        /// The state shown instead of the chart when there are no data points, or `nil` for the default.
        private let emptyState: GenericState?

        /// The binding to the selected category, or `nil` when people can't select from the chart.
        let selection: Binding<String?>?

        /// A data point paired with its position, so points sharing a name keep distinct identities.
        struct PlottedPoint: Identifiable {
            /// The position of the point in the input data.
            let id: Int
            /// The category name for the bar.
            let name: String
            /// The value associated with the category.
            let value: Int
        }

        /// The data points in input order, identified by position rather than by name.
        var plottedPoints: [PlottedPoint] {
            dataPoints.enumerated().map { PlottedPoint(id: $0.offset, name: $0.element.name, value: $0.element.value) }
        }

        /// Initializes the vertical bar chart with given data points.
        ///
        /// Each bar is annotated with its value, formatted for the environment's locale.
        /// The chart provides an Audio Graphs descriptor with its title, axes, and values.
        /// - Parameters:
        ///   - title: The title of the chart, displayed unchanged.
        ///   - nbMarks: The requested number of intervals on the Y-axis. Defaults to 5.
        ///   - xAxisLabel: The label for the X-axis, displayed unchanged.
        ///   - leftYAxisTitle: The label for the Y-axis, displayed unchanged.
        ///   - points: An array of `VerticalBarChart.DataPoint` to display. Points that share a name are stacked.
        ///   - selection: A binding to the selected category, or `nil` (the default) for a chart that people
        ///     can't select from. The chart writes the category people select along the X-axis and dims the other bars
        ///     while a category is selected. A category that isn't in the data counts as no selection.
        ///   - emptyState: The state shown instead of the chart when there are no data points. Defaults to
        ///     `nil`, which shows `GenericState.empty` with a localized "No data" message.
        public init(
            title: String,
            nbMarks: Int = 5,
            xAxisLabel: String,
            leftYAxisTitle: String,
            points: [VerticalBarChart.DataPoint],
            selection: Binding<String?>? = nil,
            emptyState: GenericState? = nil
        ) {
            self.init(
                titleText: .verbatim(title),
                nbMarks: nbMarks,
                xAxisLabelText: .verbatim(xAxisLabel),
                yAxisTitleText: .verbatim(leftYAxisTitle),
                points: points,
                selection: selection,
                emptyState: emptyState
            )
        }

        /// Initializes the vertical bar chart with localized labels.
        ///
        /// SwiftUI looks up each label in its bundle and table using the environment's locale.
        /// Each bar is annotated with its value, formatted for the environment's locale.
        /// The chart provides an Audio Graphs descriptor with its title, axes, and values.
        /// - Parameters:
        ///   - title: The localized title of the chart.
        ///   - nbMarks: The requested number of intervals on the Y-axis. Defaults to 5.
        ///   - xAxisLabel: The localized label for the X-axis.
        ///   - leftYAxisTitle: The localized label for the Y-axis.
        ///   - points: An array of `VerticalBarChart.DataPoint` to display. Points that share a name are stacked.
        ///   - selection: A binding to the selected category, or `nil` (the default) for a chart that people
        ///     can't select from. The chart writes the category people select along the X-axis and dims the other bars
        ///     while a category is selected. A category that isn't in the data counts as no selection.
        ///   - emptyState: The state shown instead of the chart when there are no data points. Defaults to
        ///     `nil`, which shows `GenericState.empty` with a localized "No data" message.
        public init(
            title: LocalizedStringResource,
            nbMarks: Int = 5,
            xAxisLabel: LocalizedStringResource,
            leftYAxisTitle: LocalizedStringResource,
            points: [VerticalBarChart.DataPoint],
            selection: Binding<String?>? = nil,
            emptyState: GenericState? = nil
        ) {
            self.init(
                titleText: .localized(title),
                nbMarks: nbMarks,
                xAxisLabelText: .localized(xAxisLabel),
                yAxisTitleText: .localized(leftYAxisTitle),
                points: points,
                selection: selection,
                emptyState: emptyState
            )
        }

        private init(
            titleText: LocalizableText,
            nbMarks: Int,
            xAxisLabelText: LocalizableText,
            yAxisTitleText: LocalizableText,
            points: [VerticalBarChart.DataPoint],
            selection: Binding<String?>?,
            emptyState: GenericState?
        ) {
            self.selection = selection
            self.emptyState = emptyState
            self.titleText = titleText
            self.nbMarks = nbMarks
            self.xAxisLabelText = xAxisLabelText
            self.yAxisTitleText = yAxisTitleText
            let domain = ChartAxis.domain(ofStacked: points.map { (name: $0.name, value: $0.value) })
            maxValue = domain.upperBound
            minValue = domain.lowerBound
            dataPoints = points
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
            return ChartColumnsView(
                categories: categories,
                values: dataPoints.map { $0.value.formatted(.number.locale(locale)) },
                axisLabels: [widestMark],
                axisTitleCount: ChartDescriptor.string(yAxisTitleText, locale: locale).isEmpty ? 0 : 1,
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

        /// The widest of the numbers shown beside the value axis.
        private var widestMark: String {
            markValues().map { $0.formatted(.number.locale(locale)) }.max { $0.count < $1.count } ?? ""
        }

        /// The chart with the given column labels.
        private func chart(_ labels: ChartColumnLabels, categories: ChartCategoryNames) -> some View {
            let spokenValues = ChartSpokenValues(plottedPoints.map { (id: $0.id, position: $0.name, value: $0.value) }, locale: locale)
            return VStack(alignment: .leading, spacing: .spacingMedium) {
                Chart {
                    // Bar Chart for Absolute Values
                    ForEach(plottedPoints) { data in
                        BarMark(
                            x: .value(xAxisLabelText.text, data.name),
                            y: .value(yAxisTitleText.text, data.value)
                        )
                        .annotation(position: .top) {
                            if labels.showsValues {
                                Text(data.value, format: .number)
                                    .font(.caption)
                                    .foregroundStyle(theme.text3)
                            }
                        }
                        .foregroundStyle(by: .value(xAxisLabelText.text, data.name))
                        .opacity(opacity(forCategory: data.name))
                        .accessibilityLabel(Text(verbatim: data.name))
                        .accessibilityValue(Text(verbatim: spokenValues[data.id] ?? ""))
                        .accessibilityHidden(spokenValues[data.id] == nil)
                    }
                }
                .chartXSelection(optional: selection)
                .chartVerticalAxisLabel(yAxisTitleText, color: theme.text3, locale: locale)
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
                }
                .accessibilityChartDescriptor(chartDescriptor(locale: locale))
            }
            .chartYScale(domain: yDomain)
            .chartLegend(showsLegend(for: categories) ? .visible : .hidden)
            .chartLegend(position: .bottom, alignment: .center, spacing: .spacingSmall)
        }

        /// The opacity of a category's bar: dimmed while another category is selected.
        /// - Parameter category: The category of the bar.
        /// - Returns: The bar's opacity.
        func opacity(forCategory category: String) -> Double {
            ChartSelection.opacity(forCategory: category, selected: selection?.wrappedValue, in: dataPoints.lazy.map(\.name))
        }

        /// The Audio Graphs description of the chart: one bar per data point, in input order, on a
        /// category axis, with the value axis from ``minValue`` to ``maxValue``.
        /// - Parameter locale: The locale used to resolve localized labels and format values.
        /// - Returns: The chart's descriptor.
        func chartDescriptor(locale: Locale) -> ChartDescriptor {
            let title = ChartDescriptor.string(titleText, locale: locale)
            let xAxisTitle = ChartDescriptor.string(xAxisLabelText, locale: locale)
            let yAxisTitle = ChartDescriptor.string(yAxisTitleText, locale: locale)
            let points = plottedPoints.map { (name: $0.name, value: Double($0.value)) }
            let range = Double(yDomain.lowerBound) ... Double(yDomain.upperBound)
            let gridlines = markValues().map(Double.init)
            return ChartDescriptor {
                AXChartDescriptor(
                    title: title,
                    xAxis: AXCategoricalDataAxisDescriptor(title: xAxisTitle, categoryOrder: ChartDescriptor.categories(points.map(\.name))),
                    yAxis: AXNumericDataAxisDescriptor(
                        title: yAxisTitle,
                        range: range,
                        gridlinePositions: gridlines,
                        valueDescriptionProvider: ChartDescriptor.numberDescription(locale: locale)
                    ),
                    series: [
                        AXDataSeriesDescriptor(
                            name: yAxisTitle,
                            isContinuous: false,
                            dataPoints: points.map { AXDataPoint(x: $0.name, y: $0.value) }
                        )
                    ]
                )
            }
        }

        /// Computes evenly spaced Y-axis values that include zero, from ``minValue`` to ``maxValue``.
        /// - Returns: An array of `Int` values for axis marks.
        func markValues() -> [Int] {
            ChartAxis.marks(in: minValue ... max(0, maxValue), intervals: nbMarks)
        }

    }

#endif

#if canImport(SwiftUI)
    import SwiftUI

    #if DEBUG
        import SnapshotPreviews

        @MainActor enum VerticalBarChartPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device

            static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("default") {
                    chart
                }

                PreviewSnapshot("accessibility5") {
                    chart.dynamicTypeSize(.accessibility5)
                }

                PreviewSnapshot("twelve-categories") {
                    VerticalBarChart(
                        title: "Downtime by Machine",
                        nbMarks: 4,
                        xAxisLabel: "Machine",
                        leftYAxisTitle: "Occurrences",
                        points: (0 ..< 12).map { VerticalBarChart.DataPoint(name: "Machine line \($0)", value: 330 - 25 * $0) }
                    )
                }
            }

            private static var chart: some View {
                VerticalBarChart(
                    title: "Downtime Reason Analysis",
                    nbMarks: 4,
                    xAxisLabel: "Category",
                    leftYAxisTitle: "Occurrences",
                    points: [
                        VerticalBarChart.DataPoint(name: "Equipment", value: 330),
                        VerticalBarChart.DataPoint(name: "Ingredient Shortage", value: 213),
                        VerticalBarChart.DataPoint(name: "Maintenance", value: 122),
                        VerticalBarChart.DataPoint(name: "Changeover", value: 30),
                        VerticalBarChart.DataPoint(name: "Quality Control", value: 21),
                        VerticalBarChart.DataPoint(name: "Other", value: 10)
                    ]
                )
            }
        }
    #endif
#endif
