#if canImport(SwiftUI)
    import CalderUIKit
    import SwiftUI

    /// The compact arrangement of a ``ListRow`` with its detail above the other parts, which share one line.
    ///
    /// The detail stays among the subviews of the row, marked with ``IsDetail``, so it keeps its state when the row
    /// switches between this layout and an `HStackLayout`.
    struct ListRowTopDetailLayout: Layout {
        /// Marks the subviews placed above the line.
        struct IsDetail: LayoutValueKey {
            static let defaultValue = false
        }

        /// The edge the detail is aligned to.
        enum DetailAlignment {
            case leading
            case trailing
        }

        let detailAlignment: DetailAlignment

        private let spacing: CGFloat = .spacingSmall
        private let line = AnyLayout(HStackLayout(alignment: .center, spacing: .spacingSmall))

        /// Makes the row's `Spacer` horizontal, as in an `HStack`.
        static var layoutProperties: LayoutProperties {
            var properties = LayoutProperties()
            properties.stackOrientation = .horizontal
            return properties
        }

        init(detailAlignment: DetailAlignment) {
            self.detailAlignment = detailAlignment
        }

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
            let (details, parts) = split(subviews)
            var size = CGSize.zero
            for detail in details {
                let detailSize = detail.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
                size.width = max(size.width, detailSize.width)
                size.height += detailSize.height + spacing
            }

            let lineProposal = ProposedViewSize(width: proposal.width, height: proposal.height.map { max(0, $0 - size.height) })
            var lineCache = line.makeCache(subviews: parts)
            let lineSize = line.sizeThatFits(proposal: lineProposal, subviews: parts, cache: &lineCache)
            return CGSize(width: max(size.width, lineSize.width), height: size.height + lineSize.height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
            let (details, parts) = split(subviews)
            var y = bounds.minY
            for detail in details {
                let size = detail.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
                let x = switch detailAlignment {
                    case .leading: bounds.minX
                    case .trailing: bounds.maxX - size.width
                }
                detail.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                y += size.height + spacing
            }

            let lineBounds = CGRect(x: bounds.minX, y: y, width: bounds.width, height: max(0, bounds.maxY - y))
            var lineCache = line.makeCache(subviews: parts)
            line.placeSubviews(in: lineBounds, proposal: ProposedViewSize(lineBounds.size), subviews: parts, cache: &lineCache)
        }

        private func split(_ subviews: Subviews) -> (details: Subviews, parts: Subviews) {
            (
                subviews[subviews.indices.filter { subviews[$0][IsDetail.self] }],
                subviews[subviews.indices.filter { !subviews[$0][IsDetail.self] }]
            )
        }
    }
#endif
