#if canImport(SwiftUI)
    import Foundation

    /// Shared value-axis scaling for Calder's bar charts.
    enum ChartAxis {
        /// Rounds a data maximum up to a nice axis maximum proportional to the data.
        ///
        /// The value is rounded up to the next multiple of its own order of magnitude, so `7` stays `7`,
        /// `15` becomes `20`, `330` becomes `400`, and `1200` becomes `2000`.
        /// - Parameter value: The largest value plotted on the axis.
        /// - Returns: The axis maximum, `Int.max` when the rounded value doesn't fit in `Int`,
        ///   or `0` when `value` is not positive.
        static func niceMaximum(for value: Int) -> Int {
            guard value > 0 else {
                return 0
            }
            var magnitude = 1
            while magnitude <= value / 10 {
                magnitude *= 10
            }
            let multiples = value / magnitude + (value % magnitude == 0 ? 0 : 1)
            let (maximum, overflow) = multiples.multipliedReportingOverflow(by: magnitude)
            return overflow ? .max : maximum
        }

        /// The value axis domain that fits bars stacked by name.
        ///
        /// Swift Charts stacks the positive values of a name above zero and the negative ones below it.
        /// - Parameter bars: The name and value of each bar.
        /// - Returns: The range from the lowest to the highest stack, both rounded away from zero with
        ///   ``niceMaximum(for:)``. It always includes zero.
        static func domain(ofStacked bars: [(name: String, value: Int)]) -> ClosedRange<Int> {
            var positive: [String: Int] = [:]
            var negative: [String: Int] = [:]
            for bar in bars {
                if bar.value > 0 {
                    positive[bar.name] = saturatedSum(positive[bar.name, default: 0], bar.value)
                } else {
                    negative[bar.name] = saturatedSum(negative[bar.name, default: 0], bar.value)
                }
            }
            let lowest = max(negative.values.min() ?? 0, -.max)
            return -niceMaximum(for: -lowest) ... niceMaximum(for: positive.values.max() ?? 0)
        }

        /// Adds two values, stopping at the smallest or largest integer instead of overflowing.
        static func saturatedSum(_ lhs: Int, _ rhs: Int) -> Int {
            let (sum, overflow) = lhs.addingReportingOverflow(rhs)
            guard overflow else {
                return sum
            }
            return rhs > 0 ? .max : .min
        }

        /// Computes evenly spaced axis marks: the multiples of one step that are in the domain.
        ///
        /// The step divides the domain into `intervals` when that is exact. Otherwise it is rounded down
        /// to 1, 2, or 5 times a power of ten.
        /// - Parameters:
        ///   - domain: The domain of the axis, which includes zero.
        ///   - intervals: The requested number of intervals. Values below one request one interval.
        /// - Returns: The marks in ascending order, which always include zero.
        static func marks(in domain: ClosedRange<Int>, intervals: Int) -> [Int] {
            let intervals = max(1, intervals)
            let exact = max(1, saturatedSum(domain.upperBound / intervals, -(domain.lowerBound / intervals)))
            let isEven = domain.lowerBound.isMultiple(of: exact) && domain.upperBound.isMultiple(of: exact)
            let step = isEven ? exact : roundedDown(exact)
            return (domain.lowerBound / step ... domain.upperBound / step).map { $0 * step }
        }

        /// The widest of the numbers shown beside an axis.
        static func widestLabel(of marks: [Int], locale: Locale) -> String {
            marks.map { $0.formatted(.number.locale(locale)) }.max { $0.count < $1.count } ?? ""
        }

        /// Rounds a positive step down to 1, 2, or 5 times a power of ten.
        private static func roundedDown(_ step: Int) -> Int {
            var magnitude = 1
            while magnitude <= step / 10 {
                magnitude *= 10
            }
            return switch step / magnitude {
                case 5...: 5 * magnitude
                case 2...: 2 * magnitude
                default: magnitude
            }
        }
    }

#endif
