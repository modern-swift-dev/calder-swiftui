#if canImport(SwiftUI)
    import SwiftUI

    /// Takes the space its subview needs when it is turned by 90 degrees, without turning it.
    ///
    /// Charts use it to measure text that Swift Charts draws vertically.
    struct ChartQuarterTurn: Layout {
        func sizeThatFits(proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
            let size = subviews[0].sizeThatFits(.unspecified)
            return CGSize(width: size.height, height: size.width)
        }

        func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
            subviews[0].place(at: bounds.origin, proposal: .unspecified)
        }
    }

#endif
