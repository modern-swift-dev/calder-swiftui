#if canImport(SwiftUI)
    import CalderTheme
    import Foundation
    import Testing

    @MainActor struct LaneChartPublicAPITests {
        @Test func `a library client can create a populated lane chart`() {
            let start = Date(timeIntervalSince1970: 0)
            let chart = LaneChart(data: [.init(name: "Design", start: start, end: start.addingTimeInterval(3600))], emptyState: .empty())

            _ = chart.body
        }
    }
#endif
