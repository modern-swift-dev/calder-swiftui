#if canImport(SwiftUI)
    import Charts
    import Foundation
    import SwiftUI

    /// Gives a line chart without points the scales its axes need, because Swift Charts draws no axis for a
    /// scale without values. The empty axes show the current day and values from zero.
    struct LineChartEmptyScales: ViewModifier {
        /// Whether the chart has no points.
        let isEmpty: Bool
        /// The desired number of marks on the Y-axis.
        let markCount: Int

        func body(content: Content) -> some View {
            if isEmpty {
                content
                    .chartXScale(domain: today)
                    .chartYScale(domain: 0 ... markCount)
            } else {
                content
            }
        }

        /// The time from the start of the current day to the start of the next one.
        private var today: ClosedRange<Date> {
            let start = Calendar.current.startOfDay(for: .now)
            return start ... (Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start)
        }
    }

#endif
