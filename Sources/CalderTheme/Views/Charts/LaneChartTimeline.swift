#if canImport(SwiftUI)
    import Charts
    import Foundation
    import SwiftUI

    /// The time axis of a lane chart, which scrolls when only a part of the plan is visible at once.
    ///
    /// While the chart scrolls, only the marks around the visible part exist. Swift Charts lays out every mark
    /// of a scrolling axis, which takes many seconds for a plan of a few hundred visible lengths.
    struct LaneChartTimeline: ViewModifier {
        /// The time from the start of the first task to the end of the last one.
        let plan: ClosedRange<Date>
        /// The length of the timeline shown at once in seconds, or `nil` to show it whole.
        let visibleLength: TimeInterval?

        /// The start of the visible part, or `nil` until the chart scrolls.
        @State private var scrollPosition: Date?

        func body(content: Content) -> some View {
            if let visibleLength {
                content
                    .chartScrollableAxes(.horizontal)
                    .chartXVisibleDomain(length: visibleLength)
                    .chartScrollPosition(x: Binding(get: { visibleStart }, set: { scrollPosition = $0 }))
                    .chartXScale(domain: plan)
                    .chartXAxis {
                        AxisMarks(position: .bottom, values: marks(visibleLength: visibleLength))
                    }
            } else {
                content
                    .chartXAxis {
                        AxisMarks(position: .bottom)
                    }
            }
        }

        /// The start of the visible part, which is the start of the plan when the plan no longer has the scroll position.
        private var visibleStart: Date {
            guard let scrollPosition, plan.contains(scrollPosition) else {
                return plan.lowerBound
            }
            return scrollPosition
        }

        /// The marks of the visible part and of the parts before and after it, about four in each.
        private func marks(visibleLength: TimeInterval) -> [Date] {
            // Whole lengths from the start of the plan keep the marks in place while the chart scrolls.
            let part = (visibleStart.timeIntervalSince(plan.lowerBound) / visibleLength).rounded(.down)
            let start = plan.lowerBound.addingTimeInterval((part - 1) * visibleLength)
            return DateBins(range: start ... start.addingTimeInterval(3 * visibleLength), desiredCount: 12)
                .thresholds
                .filter(plan.contains)
        }
    }

#endif
