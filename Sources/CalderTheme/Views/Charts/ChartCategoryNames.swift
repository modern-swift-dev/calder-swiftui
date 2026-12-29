#if canImport(SwiftUI)
    import Foundation
    import SwiftUI

    /// The category names of a chart, as its axis shows them.
    struct ChartCategoryNames {
        /// The longest name shown in full where a name takes space from the plot.
        private static let maximumLength = 24

        /// The distinct names, in order of first appearance.
        let all: [String]

        private let shortened: [String: String]

        /// Creates the names of a chart's categories.
        /// - Parameter names: The name of each data point.
        init(_ names: [String]) {
            all = ChartDescriptor.categories(names)
            let shortened = Dictionary(uniqueKeysWithValues: all.map { ($0, Self.shorten($0)) })
            // Names that would read the same once shortened stay whole, so that they can be told apart.
            self.shortened = Set(shortened.values).count == all.count ? shortened : [:]
        }

        /// Whether the chart shows a legend: it would take most of the height at accessibility text sizes, and can't
        /// tell bars apart when Swift Charts repeats its colours, after seven. The names are on the category axis in
        /// any case.
        func showLegend(at textSize: DynamicTypeSize) -> Bool {
            !textSize.isAccessibilitySize && all.count <= 7
        }

        /// Whether it is reasonable to show one word per line: some names have several words, and none has more than three.
        var canStackWords: Bool {
            (2 ... 3).contains(all.map { $0.split(separator: " ").count }.max() ?? 0)
        }

        /// The name with one word per line.
        func stacked(_ name: String) -> String {
            name.split(separator: " ").joined(separator: "\n")
        }

        /// The name with its middle left out when it is long, unless two names would then read the same.
        func short(_ name: String) -> String {
            shortened[name] ?? name
        }

        private static func shorten(_ name: String) -> String {
            guard name.count > maximumLength else {
                return name
            }
            return "\(name.prefix(maximumLength / 2))…\(name.suffix(maximumLength / 2 - 1))"
        }
    }

#endif
