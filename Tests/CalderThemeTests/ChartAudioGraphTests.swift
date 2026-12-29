#if os(iOS)
    import Accessibility
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct ChartAudioGraphTests {
        private static let english = Locale(identifier: "en_US")
        private static let french = Locale(identifier: "fr_FR")
        /// 4 May 2025 at 17:15:19 UTC.
        private static let date = Date(timeIntervalSince1970: 1_746_378_919)

        @Test func `vertical bar chart audio graph follows its data and locale`() async throws {
            func chart(_ title: String, _ points: [VerticalBarChart.DataPoint], _ locale: Locale) -> some View {
                VerticalBarChart(title: title, xAxisLabel: "Category", leftYAxisTitle: "Count", points: points)
                    .environment(\.locale, locale)
            }
            let host = HostedView(chart("Before", [.init(name: "A", value: 3), .init(name: "B", value: 7)], Self.english))
            defer { host.close() }
            #expect(values(try #require(host.chartDescriptor)) == [[3, 7]])

            host.update(chart("After", [.init(name: "C", value: 4000), .init(name: "D", value: 9000)], Self.french))

            #expect(await host.settles { host.chartDescriptor?.title == "After" })
            let descriptor = try #require(host.chartDescriptor)
            #expect((descriptor.xAxis as? AXCategoricalDataAxisDescriptor)?.categoryOrder == ["C", "D"])
            #expect(descriptor.yAxis?.range == 0 ... 9000)
            #expect(descriptor.yAxis?.valueDescriptionProvider(4000) == "4\u{202F}000")
            #expect(values(descriptor) == [[4000, 9000]])
        }

        @Test func `horizontal bar chart audio graph follows its data`() async throws {
            func chart(_ points: [HorizontalBarChart.DataPoint]) -> some View {
                HorizontalBarChart(xAxisLabel: "Category", leftYAxisTitle: "Count", points: points)
            }
            let host = HostedView(chart([.init(name: "A", value: 3)]))
            defer { host.close() }
            #expect(values(try #require(host.chartDescriptor)) == [[3]])

            host.update(chart([.init(name: "C", value: 40), .init(name: "D", value: 90)]))

            #expect(await host.settles { host.chartDescriptor.map(values) == [[40, 90]] })
            #expect((host.chartDescriptor?.xAxis as? AXCategoricalDataAxisDescriptor)?.categoryOrder == ["C", "D"])
        }

        @Test func `line chart audio graph follows its data`() async throws {
            func chart(_ points: [LineChart.DataPoint]) -> some View {
                LineChart(title: "", xAxisLabel: "Day", leftYAxisTitle: "Count", points: points)
            }
            let host = HostedView(chart([.init(date: Self.date, value: 3)]))
            defer { host.close() }
            #expect(values(try #require(host.chartDescriptor)) == [[3]])

            host.update(chart([.init(date: Self.date, value: 40), .init(date: Self.date.addingTimeInterval(86400), value: 90)]))

            #expect(await host.settles { host.chartDescriptor.map(values) == [[40, 90]] })
            #expect((host.chartDescriptor?.xAxis as? AXNumericDataAxisDescriptor)?.range == 1_746_378_919 ... 1_746_465_319)
        }

        @Test func `pareto chart audio graph follows its data`() async throws {
            func chart(_ rightYAxisTitle: String, _ points: [ParetoChart.RawDataPoint]) -> some View {
                ParetoChart(title: "", xAxisLabel: "Category", leftYAxisTitle: "Count", rightYAxisTitle: rightYAxisTitle, points: points)
            }
            let host = HostedView(chart("Share", [.init(name: "A", value: 3)]))
            defer { host.close() }
            #expect(values(try #require(host.chartDescriptor)) == [[3]])

            host.update(chart("Cumulative", [.init(name: "C", value: 100), .init(name: "D", value: 300)]))

            #expect(await host.settles { host.chartDescriptor.map(values) == [[300, 100]] })
            #expect(host.chartDescriptor?.additionalAxes.map(\.title) == ["Cumulative"])
        }

        @Test func `lane chart audio graph follows its data`() async throws {
            func chart(_ tasks: [LaneChart.DataPoint]) -> some View {
                LaneChart(data: tasks)
            }
            let host = HostedView(chart([.init(name: "A", start: Self.date, end: Self.date.addingTimeInterval(3600))]))
            defer { host.close() }
            #expect((try #require(host.chartDescriptor).xAxis as? AXCategoricalDataAxisDescriptor)?.categoryOrder == ["A"])

            host.update(chart([.init(name: "B", start: Self.date, end: Self.date.addingTimeInterval(7200))]))

            #expect(await host.settles {
                (host.chartDescriptor?.xAxis as? AXCategoricalDataAxisDescriptor)?.categoryOrder == ["B"]
            })
            #expect(host.chartDescriptor.map(values) == [[1_746_378_919], [1_746_386_119]])
        }

        @Test func `line chart audio graph includes the time of points on the same day`() throws {
            let points = (0 ..< 3).map { LineChart.DataPoint(date: Self.date.addingTimeInterval(Double($0) * 3600), value: $0) }
            let host = HostedView(
                LineChart(title: "", xAxisLabel: "Time", leftYAxisTitle: "Count", points: points).environment(\.locale, Self.english)
            )
            defer { host.close() }

            let axis = try #require(host.chartDescriptor?.xAxis as? AXNumericDataAxisDescriptor)
            #expect([0, 3600, 7200].map { axis.valueDescriptionProvider(1_746_378_919 + $0) } == [
                "May 4, 2025 at 5:15\u{202F}PM", "May 4, 2025 at 6:15\u{202F}PM", "May 4, 2025 at 7:15\u{202F}PM"
            ])
        }

        private func values(_ descriptor: AXChartDescriptor) -> [[Double?]] {
            descriptor.series.map { $0.dataPoints.map { $0.yValue?.__number } }
        }
    }
#endif
