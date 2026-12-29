#if canImport(MapKit) && canImport(UIKit) && !os(watchOS)

    import CoreLocation

    /// Finds the first of many clusters near a coordinate, without comparing the coordinate with all of them.
    ///
    /// The grid's cells are at least as large as the clustering radius, so everything within the radius of a
    /// coordinate is in the coordinate's cell or one of its neighbours. Clusters are known by their index.
    struct ClusterGrid {

        private struct Cell: Hashable {
            let row: Double
            let column: Double
        }

        private let radius: CLLocationDegrees
        private let rowHeight: CLLocationDegrees
        private let columnCount: Double
        private var clusters: [Cell: [Int]] = [:]
        private var coordinates: [Int: CLLocationCoordinate2D] = [:]

        /// Creates an empty grid.
        /// - Parameter radius: The largest distance, in degrees, at which a cluster is near a coordinate.
        init(radius: CLLocationDegrees) {
            self.radius = radius
            // The margin keeps rounding from putting two coordinates a radius apart two cells away from each other.
            rowHeight = max(radius * 1.001, 1e-6)
            columnCount = max(1, (360 / rowHeight).rounded(.down))
        }

        /// Adds a cluster, or moves it when it's already in the grid.
        mutating func place(_ cluster: Int, at coordinate: CLLocationCoordinate2D) {
            let previousCell = coordinates[cluster].flatMap(cell)
            let newCell = cell(for: coordinate)
            coordinates[cluster] = coordinate
            guard previousCell != newCell else {
                return
            }
            if let previousCell {
                clusters[previousCell]?.removeAll { $0 == cluster }
            }
            if let newCell {
                clusters[newCell, default: []].append(cluster)
            }
        }

        /// Returns the lowest index of a cluster within the radius of a coordinate, or `nil` if there is none.
        func firstCluster(near coordinate: CLLocationCoordinate2D) -> Int? {
            guard let center = cell(for: coordinate) else {
                return nil
            }
            // The columns go around the globe, so with fewer than three they are their own neighbours.
            let columns = Set([-1, 0, 1].map { (center.column + $0 + columnCount).truncatingRemainder(dividingBy: columnCount) })
            var first: Int?
            for row in [center.row - 1, center.row, center.row + 1] {
                for column in columns {
                    for cluster in clusters[Cell(row: row, column: column)] ?? [] where cluster < first ?? .max {
                        if let other = coordinates[cluster], coordinate.isNear(other, threshold: radius) {
                            first = cluster
                        }
                    }
                }
            }
            return first
        }

        /// The cell that contains a coordinate, or `nil` for a coordinate that isn't near any other, such as NaN.
        private func cell(for coordinate: CLLocationCoordinate2D) -> Cell? {
            guard coordinate.latitude.isFinite, coordinate.longitude.isFinite else {
                return nil
            }
            let turns = coordinate.longitude / 360
            let column = ((turns - turns.rounded(.down)) * columnCount).rounded(.down)
            return Cell(row: (coordinate.latitude / rowHeight).rounded(.down), column: min(column, columnCount - 1))
        }
    }
#endif
