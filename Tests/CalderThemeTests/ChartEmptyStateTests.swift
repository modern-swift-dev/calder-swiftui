#if canImport(SwiftUI)
    @testable import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @MainActor struct ChartEmptyStateTests {
        private static let english = Locale(identifier: "en_US")
        private static let date = Date(timeIntervalSince1970: 1_746_378_919)

        @Test func `the default empty state message comes from the catalog`() {
            #expect(String(localized: ChartEmptyState.message) == "No data")
        }

        @Test func `charts without data show the default empty state`() {
            let states = [
                VerticalBarChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: []).displayedState(locale: Self.english),
                HorizontalBarChart(xAxisLabel: "", leftYAxisTitle: "", points: []).displayedState(locale: Self.english),
                LineChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: []).displayedState(locale: Self.english),
                ParetoChart(title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "", points: [])
                    .displayedState(locale: Self.english),
                LaneChart(data: []).displayedState(locale: Self.english)
            ]

            for state in states {
                guard case let .empty(message, _) = state else {
                    Issue.record("Expected .empty, got \(state)")
                    continue
                }
                #expect(message == "No data")
            }
        }

        @Test func `charts without data show a custom empty state`() {
            let custom = GenericState.error("Nothing yet")
            let states = [
                VerticalBarChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: [], emptyState: custom)
                    .displayedState(locale: Self.english),
                VerticalBarChart(
                    title: LocalizedStringResource(stringLiteral: ""), xAxisLabel: "", leftYAxisTitle: "", points: [], emptyState: custom
                ).displayedState(locale: Self.english),
                HorizontalBarChart(xAxisLabel: "", leftYAxisTitle: "", points: [], emptyState: custom).displayedState(locale: Self.english),
                HorizontalBarChart(
                    xAxisLabel: LocalizedStringResource(stringLiteral: ""), leftYAxisTitle: "", points: [], emptyState: custom
                ).displayedState(locale: Self.english),
                LineChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: [], emptyState: custom).displayedState(locale: Self.english),
                LineChart(
                    title: LocalizedStringResource(stringLiteral: ""), xAxisLabel: "", leftYAxisTitle: "", points: [], emptyState: custom
                ).displayedState(locale: Self.english),
                ParetoChart(title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "", points: [], emptyState: custom)
                    .displayedState(locale: Self.english),
                ParetoChart(
                    title: LocalizedStringResource(stringLiteral: ""), xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "",
                    points: [], emptyState: custom
                ).displayedState(locale: Self.english),
                LaneChart(data: [], emptyState: custom).displayedState(locale: Self.english)
            ]

            for state in states {
                guard case let .error(message, _) = state else {
                    Issue.record("Expected .error, got \(state)")
                    continue
                }
                #expect(message == "Nothing yet")
            }
        }

        @Test func `charts with data display the chart`() {
            let states = [
                VerticalBarChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: [.init(name: "A", value: 0)])
                    .displayedState(locale: Self.english),
                HorizontalBarChart(xAxisLabel: "", leftYAxisTitle: "", points: [.init(name: "A", value: 1)])
                    .displayedState(locale: Self.english),
                LineChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: [.init(date: Self.date, value: 1)])
                    .displayedState(locale: Self.english),
                ParetoChart(title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "", points: [.init(name: "A", value: 0)])
                    .displayedState(locale: Self.english),
                LaneChart(data: [.init(name: "A", start: Self.date, end: Self.date)], emptyState: .error("Nothing yet"))
                    .displayedState(locale: Self.english)
            ]

            for state in states {
                guard case .displaying = state else {
                    Issue.record("Expected .displaying, got \(state)")
                    continue
                }
            }
        }

        @Test func `an empty line chart that is displayed draws its axes`() throws {
            // Without titles, everything the chart draws belongs to its axes.
            let bitmap = try render(LineChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: [], emptyState: .displaying))
            #expect(isDrawn(bitmap, x: 0 ..< 80, y: 0 ..< 240))
            #expect(isDrawn(bitmap, x: 80 ..< 320, y: 240 ..< 320))
        }

        private func render(_ chart: some View) throws -> RenderedBitmap {
            try #require(RenderedBitmap(rendering: chart.frame(width: 320, height: 320).environment(\.locale, Self.english)))
        }

        private func isDrawn(_ bitmap: RenderedBitmap, x: Range<Int>, y: Range<Int>) -> Bool {
            y.contains { y in x.contains { bitmap.pixel(x: $0, y: y).alpha > 30 } }
        }

        #if os(iOS)
            @Test func `an empty chart renders the localized no data message`() {
                let chart = VerticalBarChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: [])
                    .environment(\.locale, Self.english)
                let labels = AccessibilityTree.elements(of: chart).compactMap(\.label)

                #expect(labels.contains("No data"))
            }
        #endif
    }
#endif
