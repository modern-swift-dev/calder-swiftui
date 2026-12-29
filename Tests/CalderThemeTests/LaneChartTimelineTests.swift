#if os(iOS)
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct LaneChartTimelineTests {
        private static let date = Date(timeIntervalSince1970: 1_746_378_919)
        private static let hour = 3600.0
        private static let day = 24 * hour

        @Test func `a nine hour plan is shown whole`() async {
            let host = HostedView(LaneChart(data: (0 ..< 9).map { task("Step \($0)", start: Double($0) * Self.hour, duration: Self.hour) }))
            defer { host.close() }

            #expect(await host.settles { visibleFraction(of: host) == 1 })
        }

        @Test func `a plan without task durations is shown whole`() async {
            let host = HostedView(LaneChart(data: [task("Kick-off", start: 0, duration: 0), task("Release", start: 300 * Self.day, duration: 0)]))
            defer { host.close() }

            #expect(await host.settles { visibleFraction(of: host) == 1 })
        }

        @Test func `a long plan scrolls and shows a range in which its tasks can be read`() async throws {
            let host = HostedView(LaneChart(data: (0 ..< 400).map { task("Step \($0 % 6)", start: Double($0) * Self.day, duration: Self.hour) }))
            defer { host.close() }

            #expect(await host.settles { visibleFraction(of: host) < 1 })
            let scrollView = try #require(host.scrollViews.first)
            let hourWidth = scrollView.contentSize.width / (400 * 24)
            #expect(hourWidth >= 10)
            #expect(hourWidth < scrollView.bounds.width / 4)
        }

        @Test func `a long plan lays out about as fast as a short one`() {
            // Laying out every axis mark of the 400-day plan took more than ten times as long.
            let short = layoutTime(days: 100)
            let long = min(layoutTime(days: 400), layoutTime(days: 400))

            #expect(long < short * 6)
        }

        private func layoutTime(days: Int) -> Duration {
            let tasks = (0 ..< days).map { task("Step \($0 % 6)", start: Double($0) * Self.day, duration: Self.hour) }
            return ContinuousClock().measure {
                HostedView(LaneChart(data: tasks)).close()
            }
        }

        private func task(_ name: String, start: TimeInterval, duration: TimeInterval) -> LaneChart.DataPoint {
            .init(name: name, start: Self.date.addingTimeInterval(start), end: Self.date.addingTimeInterval(start + duration))
        }

        /// The part of the timeline that is visible without scrolling.
        private func visibleFraction(of host: HostedView<some View>) -> Double {
            host.scrollViews.map { min(1, $0.bounds.width / max(1, $0.contentSize.width)) }.min() ?? 1
        }
    }
#endif
