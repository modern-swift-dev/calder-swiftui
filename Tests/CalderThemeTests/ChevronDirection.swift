#if canImport(SwiftUI)
    import Foundation

    /// The way a chevron drawn in a bitmap points.
    enum ChevronDirection: Sendable {
        case down
        case left
        case right
        case up

        /// Finds the chevron in a part of `bitmap` that holds nothing else over a plain background.
        /// - Parameters:
        ///   - bitmap: The bitmap to search.
        ///   - columns: The columns to search. The background is the pixel at the top left of the searched part.
        ///   - rows: The rows to search.
        /// - Returns: `nil` when that part of the bitmap is plain.
        init?(in bitmap: RenderedBitmap, columns: Range<Int>, rows: Range<Int>) {
            let background = bitmap.pixel(x: columns.lowerBound, y: rows.lowerBound)
            let ink = columns.flatMap { x in rows.map { y in (x: x, y: y) } }
                .filter { !bitmap.pixel(x: $0.x, y: $0.y).isClose(to: background, tolerance: 40) }
            guard let minX = ink.map(\.x).min(), let maxX = ink.map(\.x).max(),
                  let minY = ink.map(\.y).min(), let maxY = ink.map(\.y).max() else {
                return nil
            }

            // The tip is in the middle of the far side, and the arms end at the corners of the near side.
            func mean(_ values: [Int]) -> Double {
                Double(values.reduce(0, +)) / Double(max(values.count, 1))
            }
            let horizontal = mean(ink.filter { $0.y == (minY + maxY) / 2 }.map(\.x)) - mean(ink.filter { $0.y == minY }.map(\.x))
            let vertical = mean(ink.filter { $0.x == (minX + maxX) / 2 }.map(\.y)) - mean(ink.filter { $0.x == minX }.map(\.y))
            if abs(horizontal) > abs(vertical) {
                self = horizontal > 0 ? .right : .left
            } else {
                self = vertical > 0 ? .down : .up
            }
        }
    }
#endif
