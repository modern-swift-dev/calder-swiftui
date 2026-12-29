#if os(iOS)
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct ChartVoiceOverTests {
        private static let english = Locale(identifier: "en_US")
        private static let french = Locale(identifier: "fr_FR")
        /// 4 May 2025 at 17:15:19 UTC.
        private static let date = Date(timeIntervalSince1970: 1_746_378_919)

        @Test func `each pareto category is read once with its count and cumulative percentage`() {
            let chart = ParetoChart(
                title: "Downtime", xAxisLabel: "Category", leftYAxisTitle: "Occurrences", rightYAxisTitle: "Cumulative",
                points: [.init(name: "Changeover", value: 500), .init(name: "Equipment", value: 1500)]
            )

            #expect(marks(chart, named: ["Equipment", "Changeover"]) == ["Equipment: 1,500, 75%", "Changeover: 500, 100%"])
        }

        @Test func `each vertical bar is read once`() {
            let chart = VerticalBarChart(
                title: "Downtime", xAxisLabel: "Category", leftYAxisTitle: "Occurrences",
                points: [.init(name: "Equipment", value: 1500), .init(name: "Changeover", value: -30)]
            )

            #expect(marks(chart, named: ["Equipment", "Changeover"]) == ["Equipment: 1,500", "Changeover: -30"])
        }

        @Test func `each horizontal bar is read once`() {
            let chart = HorizontalBarChart(
                xAxisLabel: "Category", leftYAxisTitle: "Occurrences",
                points: [.init(name: "Equipment", value: 1500), .init(name: "Changeover", value: 30)]
            )

            #expect(marks(chart, named: ["Equipment", "Changeover"]) == ["Equipment: 1,500", "Changeover: 30"])
        }

        @Test func `each line chart point is read once with its date and value`() {
            let chart = LineChart(
                title: "Trend", xAxisLabel: "Day", leftYAxisTitle: "Count",
                points: (0 ..< 3).map { .init(date: Self.date.addingTimeInterval(Double($0) * 86400), value: $0 * 1500) }
            )

            #expect(marks(chart, named: ["2025"]) == ["May 4, 2025: 0", "May 5, 2025: 1,500", "May 6, 2025: 3,000"])
        }

        @Test func `line chart points of the same day are read with their time`() {
            let chart = LineChart(
                title: "Trend", xAxisLabel: "Time", leftYAxisTitle: "Count",
                points: [.init(date: Self.date, value: 7), .init(date: Self.date.addingTimeInterval(3600), value: 9)]
            )

            #expect(marks(chart, named: ["2025"]) == ["May 4, 2025 at 5:15\u{202F}PM: 7", "May 4, 2025 at 6:15\u{202F}PM: 9"])
        }

        @Test func `a single line chart point is read`() {
            let chart = LineChart(title: "", xAxisLabel: "Day", leftYAxisTitle: "Count", points: [.init(date: Self.date, value: 7)])

            #expect(marks(chart, named: ["2025"]) == ["May 4, 2025: 7"])
        }

        @Test func `stacked bars that share a name are read once with each value`() {
            let vertical = VerticalBarChart(
                title: "", xAxisLabel: "Category", leftYAxisTitle: "Count",
                points: [.init(name: "Other", value: 20), .init(name: "Equipment", value: 9), .init(name: "Other", value: 15)]
            )
            let horizontal = HorizontalBarChart(
                xAxisLabel: "Category", leftYAxisTitle: "Count",
                points: [.init(name: "Other", value: 20), .init(name: "Equipment", value: 9), .init(name: "Other", value: 15)]
            )

            #expect(marks(vertical, named: ["Other", "Equipment"]) == ["Other: 20, 15", "Equipment: 9"])
            #expect(marks(horizontal, named: ["Other", "Equipment"]) == ["Other: 20, 15", "Equipment: 9"])
        }

        @Test func `line chart points that share a date are read once with each value`() {
            let chart = LineChart(
                title: "", xAxisLabel: "Day", leftYAxisTitle: "Count",
                points: [.init(date: Self.date, value: 7), .init(date: Self.date, value: 8), .init(date: Self.date.addingTimeInterval(86400), value: 9)]
            )

            #expect(marks(chart, named: ["2025"]) == ["May 4, 2025 at 5:15\u{202F}PM: 7, 8", "May 5, 2025 at 5:15\u{202F}PM: 9"])
        }

        @Test func `marks are read in the locale of the environment`() {
            let chart = ParetoChart(
                title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "", points: [.init(name: "Equipment", value: 1500)]
            )

            #expect(marks(chart, named: ["Equipment"], locale: Self.french) == ["Equipment: 1\u{202F}500, 100\u{00A0}%"])
        }

        /// The label and value of every element whose label contains one of `names`.
        private func marks(_ chart: some View, named names: [String], locale: Locale = Self.english) -> [String] {
            AccessibilityTree.elements(of: chart.environment(\.locale, locale))
                .filter { element in names.contains { element.label?.contains($0) == true } }
                .map { "\($0.label ?? ""): \($0.value ?? "")" }
        }
    }
#endif
