#if canImport(SwiftUI)
    import Foundation

    /// The values VoiceOver reads for the marks of a chart, one element per category or date.
    ///
    /// Swift Charts merges marks that share a position and describes them with a total or a range. To
    /// have each position read once with its real values, the first mark reads the values of all marks
    /// at that position, and a chart hides the others from accessibility.
    struct ChartSpokenValues {
        private var valuesByID: [Int: String] = [:]

        /// Collects the values to read.
        /// - Parameters:
        ///   - points: The identifier, position, and value of each mark, in plotted order.
        ///   - locale: The locale used to format the values.
        init(_ points: [(id: Int, position: some Hashable, value: Int)], locale: Locale) {
            for marks in Dictionary(grouping: points, by: \.position).values {
                let values = marks.map { $0.value.formatted(.number.locale(locale)) }
                valuesByID[marks[0].id] = values.formatted(.list(type: .and, width: .narrow).locale(locale))
            }
        }

        /// The text to read for a mark, or `nil` when an earlier mark reads its value.
        subscript(id: Int) -> String? {
            valuesByID[id]
        }
    }

#endif
