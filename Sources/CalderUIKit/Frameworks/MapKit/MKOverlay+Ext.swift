#if canImport(Darwin)
    #if canImport(MapKit) && !os(watchOS)
        import Foundation
        import MapKit

        public extension Sequence<MKOverlay> {

            /// Calculates the bounding `MKMapRect` that encloses all overlays in the sequence.
            ///
            /// The rectangle is the narrowest one that covers every overlay, so for overlays on both sides of the
            /// 180th meridian it extends past the meridian instead of spanning the world.
            /// - Returns: An optional `MKMapRect` representing the smallest rectangle that contains all overlays, or `nil` if the sequence is empty.
            func boundingRect() -> MKMapRect? {
                let rects = map(\.boundingMapRect)
                guard let first = rects.first else {
                    return nil
                }
                let union = rects.dropFirst().reduce(first) { $0.union($1) }

                // No rectangle across the meridian can be narrower than one that spans at most half the world.
                let worldWidth = MKMapSize.world.width
                guard union.width > worldWidth / 2 else {
                    return union
                }

                // Order the overlays around the globe, starting in the world's own rectangle.
                let spans = rects.filter { !$0.isNull }.map { rect in
                    let offset = rect.minX.truncatingRemainder(dividingBy: worldWidth)
                    let west = offset < 0 ? offset + worldWidth : offset
                    return (west: west, east: west + rect.width)
                }.sorted { $0.west < $1.west }
                let furthestEast = spans.map(\.east).max() ?? 0

                // The narrowest rectangle starts after the largest gap between neighbouring overlays. The gap across
                // the meridian gives the union. Another one only wins when it is larger by a map point, about 15 cm, so
                // that rounding doesn't decide between equal gaps.
                var largestGap = worldWidth - union.width
                var west: Double?
                var east = furthestEast - worldWidth
                for span in spans {
                    if span.west - east > largestGap + 1 {
                        largestGap = span.west - east
                        west = span.west
                    }
                    east = Swift.max(east, span.east)
                }
                return west.map { MKMapRect(x: $0, y: union.minY, width: worldWidth - largestGap, height: union.height) } ?? union
            }
        }
    #endif

#endif
