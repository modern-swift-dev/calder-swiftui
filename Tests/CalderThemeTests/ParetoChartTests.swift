#if canImport(SwiftUI)
    import Accessibility
    @testable import CalderTheme
    import Foundation
    import Testing

    @MainActor struct ParetoChartTests {
        private static let english = Locale(identifier: "en_US")

        @Test func `cumulative percentages have at most two fraction digits`() throws {
            let chart = ParetoChart(
                title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "",
                points: [.init(name: "A", value: 7), .init(name: "B", value: 5), .init(name: "C", value: 2)]
            )

            #expect(chart.percentValue(for: 1, locale: Self.english) == "14.29%")
            let axis = try #require(
                chart.chartDescriptor(locale: Self.english).makeChartDescriptor().additionalAxes.first as? AXNumericDataAxisDescriptor
            )
            #expect(axis.valueDescriptionProvider(12.0 / 14) == "85.71%")
        }

        @Test func `points are sorted by descending value before plotting`() {
            let points: [ParetoChart.RawDataPoint] = [
                .init(name: "Small", value: 20),
                .init(name: "Large", value: 100),
                .init(name: "Medium", value: 80)
            ]

            let computed = points.computedPoints

            #expect(computed.map(\.name) == ["Large", "Medium", "Small"])
            #expect(computed.map(\.value) == [100, 80, 20])
            // Cumulative share scaled to the 100 axis maximum: 50%, 90%, 100%.
            #expect(computed.map(\.cumulated) == [50, 90, 100])
        }

        @Test func `negative values are clamped to zero`() {
            let point = ParetoChart.RawDataPoint(name: "Refund", value: -20)

            #expect(point.value == 0)
        }

        @Test func `negative values do not push the cumulative share past the axis maximum`() {
            let points: [ParetoChart.RawDataPoint] = [
                .init(name: "A", value: 100),
                .init(name: "B", value: -10),
                .init(name: "C", value: 100)
            ]

            let computed = points.computedPoints

            // Scaled to the 100 axis maximum: 50%, 100%, then the clamped point adds nothing.
            #expect(computed.map(\.name) == ["A", "C", "B"])
            #expect(computed.map(\.cumulated) == [50, 100, 100])
        }

        @Test func `only negative values produce a zero total without division by zero`() {
            let computed = [ParetoChart.RawDataPoint(name: "A", value: -5)].computedPoints

            #expect(computed.map(\.cumulated) == [0])
        }

        @Test func `points that share a name become one category`() throws {
            let chart = ParetoChart(title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "", points: [
                .init(name: "Equipment", value: 30),
                .init(name: "Other", value: 20),
                .init(name: "Changeover", value: 10),
                .init(name: "Other", value: 20)
            ])

            let descriptor = chart.chartDescriptor(locale: Self.english).makeChartDescriptor()

            #expect(chart.maxValue == 40)
            let points = try #require(descriptor.series.first).dataPoints
            #expect(points.map(\.xValue.__category) == ["Other", "Equipment", "Changeover"])
            #expect(points.map { $0.yValue?.__number } == [40, 30, 10])
            #expect(points.map { $0.__additionalValues.map(\.__number) } == [[0.5], [0.875], [1]])
        }
    }
#endif
