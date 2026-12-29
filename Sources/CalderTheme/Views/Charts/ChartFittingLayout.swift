#if canImport(SwiftUI)
    import SwiftUI

    /// Gives a chart the ideal size its category labels need, so that `ViewThatFits` can choose
    /// between several ways to draw them.
    ///
    /// The first subview is the chart. The second one is as long as the space the chart needs outside its
    /// plot along `axis`, and as long as the whole chart needs across it. The others are samples of what
    /// each category shows, with the space around it. Only the chart is meant to be visible.
    struct ChartFittingLayout: Layout {
        /// The axis along which the chart places its categories.
        let axis: Axis
        /// The number of categories.
        let count: Int

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
            let isMeasured = axis == .horizontal ? proposal.width == nil : proposal.height == nil
            guard isMeasured else {
                return subviews[0].sizeThatFits(proposal)
            }
            let outside = subviews[1].sizeThatFits(.unspecified)
            let samples = subviews.dropFirst(2).map { $0.sizeThatFits(.unspecified) }
            switch axis {
                case .horizontal:
                    let width = outside.width + (samples.map(\.width).max() ?? 0) * CGFloat(count)
                    return CGSize(width: width, height: proposal.height ?? outside.height)
                case .vertical:
                    let height = outside.height + (samples.map(\.height).max() ?? 0) * CGFloat(count)
                    return CGSize(width: proposal.width ?? outside.width, height: height)
            }
        }

        func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
            subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
            for sample in subviews.dropFirst() {
                sample.place(at: bounds.origin, proposal: .unspecified)
            }
        }
    }

#endif
