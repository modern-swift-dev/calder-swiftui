#if canImport(SwiftUI)
    import Accessibility
    @testable import CalderTheme
    import Foundation
    import SwiftUI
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
            #expect(computed.map(\.share) == [0.5, 0.9, 1])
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

            // The clamped point adds nothing.
            #expect(computed.map(\.name) == ["A", "C", "B"])
            #expect(computed.map(\.share) == [0.5, 1, 1])
        }

        @Test func `only negative values produce a zero total without division by zero`() {
            let computed = [ParetoChart.RawDataPoint(name: "A", value: -5)].computedPoints

            #expect(computed.map(\.share) == [0])
        }

        @Test func `the cumulative line ends at 100 percent for any maximum value`() throws {
            var chart = ParetoChart(
                title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "",
                points: [.init(name: "A", value: 300), .init(name: "B", value: 100)]
            )
            let expected = try topOfLine(chart)

            chart.maxValue = 1000

            #expect(try topOfLine(chart) == expected)
        }

        @Test func `totals past the largest integer give correct shares`() throws {
            let chart = ParetoChart(title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "", points: [
                .init(name: "B", value: .max), .init(name: "A", value: .max), .init(name: "A", value: .max), .init(name: "C", value: 1)
            ])

            let points = try #require(chart.chartDescriptor(locale: Self.english).makeChartDescriptor().series.first).dataPoints

            #expect(points.map(\.xValue.__category) == ["A", "B", "C"])
            let shares = points.compactMap { $0.__additionalValues.first?.__number }
            #expect(shares.map { $0.formatted(.chartPercent(locale: Self.english)) } == ["66.67%", "100%", "100%"])
        }

        /// The first row of the rendered chart that has the red of the cumulative line.
        private func topOfLine(_ chart: ParetoChart) throws -> Int {
            let bitmap = try #require(RenderedBitmap(rendering: chart.frame(width: 320, height: 320)))
            let row = (0 ..< bitmap.height).first { y in
                (0 ..< bitmap.width).contains { x in
                    let pixel = bitmap.pixel(x: x, y: y)
                    return pixel.red > 150 && pixel.green < 90 && pixel.blue < 90
                }
            }
            return try #require(row)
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
