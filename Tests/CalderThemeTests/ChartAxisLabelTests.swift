// The expected sizes are those of iOS and macOS text.
#if os(iOS) || os(macOS)
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct ChartAxisLabelTests {
        private static let date = Date(timeIntervalSince1970: 1_746_378_919)
        /// The padding every chart keeps around its content.
        private static let padding = 24

        @Test func `line chart draws its x axis label`() throws {
            #expect(try render(line(x: "Category", y: "Count")) != render(line(x: "Zebra", y: "Count")))
        }

        @Test func `vertical bar chart draws its x axis label`() throws {
            func chart(_ label: String) -> some View {
                VerticalBarChart(title: "", xAxisLabel: label, leftYAxisTitle: "Count", points: [.init(name: "A", value: 3)])
            }
            #expect(try render(chart("Category")) != render(chart("Zebra")))
        }

        @Test func `pareto chart draws its x axis label`() throws {
            func chart(_ label: String) -> some View {
                ParetoChart(title: "", xAxisLabel: label, leftYAxisTitle: "Count", rightYAxisTitle: "%", points: [.init(name: "A", value: 3)])
            }
            #expect(try render(chart("Category")) != render(chart("Zebra")))
        }

        @Test func `horizontal bar chart draws both axis labels`() throws {
            let reference = try render(horizontal(category: "Category", value: "Count"))

            #expect(try render(horizontal(category: "Zebra", value: "Count")) != reference)
            #expect(try render(horizontal(category: "Category", value: "Total")) != reference)
        }

        @Test func `empty axis labels take no space`() throws {
            let line = try render(line(x: "", y: ""))
            let horizontal = try render(horizontal(category: "", value: ""))

            for bitmap in [line, horizontal] {
                let columns = (0 ..< bitmap.width).filter { x in (0 ..< bitmap.height).contains { bitmap.pixel(x: x, y: $0).alpha > 30 } }
                let rows = (0 ..< bitmap.height).filter { y in (0 ..< bitmap.width).contains { bitmap.pixel(x: $0, y: y).alpha > 30 } }
                #expect(try abs(#require(columns.first) - Self.padding) <= 5)
                #expect(try abs(#require(rows.last) - (bitmap.height - Self.padding)) <= 5)
            }
        }

        private func line(x: String, y: String) -> LineChart {
            LineChart(title: "", xAxisLabel: x, leftYAxisTitle: y, points: [
                .init(date: Self.date, value: 100), .init(date: Self.date.addingTimeInterval(86400), value: 300)
            ])
        }

        private func horizontal(category: String, value: String) -> HorizontalBarChart {
            HorizontalBarChart(xAxisLabel: category, leftYAxisTitle: value, points: [.init(name: "A", value: 3)])
        }

        private func render(_ chart: some View) throws -> RenderedBitmap {
            try #require(RenderedBitmap(rendering: chart.frame(width: 320, height: 320).environment(\.locale, Locale(identifier: "en_US"))))
        }
    }
#endif
