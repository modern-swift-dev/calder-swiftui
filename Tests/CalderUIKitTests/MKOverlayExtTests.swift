#if canImport(MapKit) && !os(watchOS)
    import CalderUIKit
    import CoreLocation
    import Foundation
    import MapKit
    import Testing

    struct MKOverlayExtTests {

        // MARK: - boundingRect Tests

        @Test func `bounding rect empty sequence`() {
            let overlays: [MKOverlay] = []
            let rect = overlays.boundingRect()
            #expect(rect == nil)
        }

        @Test func `bounding rect single overlay`() {
            let circle = MKCircle(center: CLLocationCoordinate2D(40, -100), radius: 1000)
            let overlays: [MKOverlay] = [circle]
            let rect = overlays.boundingRect()
            #expect(rect != nil)
            if let rect {
                #expect(rect.width > 0)
                #expect(rect.height > 0)
            }
        }

        @Test func `bounding rect multiple overlays`() {
            let circle1 = MKCircle(center: CLLocationCoordinate2D(40, -100), radius: 1000)
            let circle2 = MKCircle(center: CLLocationCoordinate2D(41, -99), radius: 2000)
            let overlays: [MKOverlay] = [circle1, circle2]
            let rect = overlays.boundingRect()
            #expect(rect != nil)
            if let rect {
                #expect(rect.width > circle1.boundingMapRect.width)
                #expect(rect.height > circle1.boundingMapRect.height)
            }
        }

        @Test func `bounding rect with polygon`() {
            var coords = [
                CLLocationCoordinate2D(40, -100),
                CLLocationCoordinate2D(41, -100),
                CLLocationCoordinate2D(41, -99),
                CLLocationCoordinate2D(40, -99)
            ]
            let polygon = MKPolygon(coordinates: &coords, count: coords.count)
            let overlays: [MKOverlay] = [polygon]
            let rect = overlays.boundingRect()
            #expect(rect != nil)
        }

        @Test func `bounding rect mixed overlays`() {
            let circle = MKCircle(center: CLLocationCoordinate2D(40, -100), radius: 1000)
            var coords = [
                CLLocationCoordinate2D(42, -98),
                CLLocationCoordinate2D(43, -98),
                CLLocationCoordinate2D(43, -97),
                CLLocationCoordinate2D(42, -97)
            ]
            let polygon = MKPolygon(coordinates: &coords, count: coords.count)
            let overlays: [MKOverlay] = [circle, polygon]
            let rect = overlays.boundingRect()
            #expect(rect != nil)
        }

        @Test func `bounding rect contains all overlays`() {
            let circle1 = MKCircle(center: CLLocationCoordinate2D(40, -100), radius: 500)
            let circle2 = MKCircle(center: CLLocationCoordinate2D(42, -98), radius: 500)
            let overlays: [MKOverlay] = [circle1, circle2]
            let rect = overlays.boundingRect()

            #expect(rect != nil)
            if let rect {
                #expect(rect.contains(circle1.boundingMapRect))
                #expect(rect.contains(circle2.boundingMapRect))
            }
        }

        // MARK: - The 180th meridian

        /// The width of one degree of longitude in map points.
        private let degree = MKMapSize.world.width / 360

        private func circle(_ longitude: CLLocationDegrees) -> MKCircle {
            MKCircle(center: CLLocationCoordinate2D(-17, longitude), radius: 1000)
        }

        @Test(arguments: [[179.5, -179.5], [-179.5, 179.5]])
        func `bounding rect across the 180th meridian takes the narrower side`(longitudes: [CLLocationDegrees]) throws {
            let rect = try #require((longitudes.map(circle) as [any MKOverlay]).boundingRect())

            // One degree between the centers, and about 0.02 degrees for the two radii at this latitude.
            #expect(abs(rect.width / degree - 1.0188) < 0.001)
            #expect(rect.contains(circle(179.5).boundingMapRect))
            #expect(rect.contains(circle(-179.5).boundingMapRect.offsetBy(dx: MKMapSize.world.width, dy: 0)))
        }

        @Test func `bounding rect across the 180th meridian with several overlays`() throws {
            let rect = try #require(([-175.0, 170.0, 178.0, -179.0].map(circle) as [any MKOverlay]).boundingRect())

            #expect(abs(rect.width / degree - 15.0188) < 0.001)
            #expect(rect.contains(circle(170).boundingMapRect))
        }

        @Test func `bounding rect across the 180th meridian ignores overlays without an extent`() throws {
            let overlays: [MKOverlay] = [circle(179.5), MKPolygon(coordinates: [], count: 0), circle(-179.5)]
            let rect = try #require(overlays.boundingRect())

            #expect(abs(rect.width / degree - 1.0188) < 0.001)
        }

        @Test(arguments: [[-80.0, 80.0], [-120.0, 0.0, 120.0], [-179.999], [179.999]])
        func `bounding rect elsewhere is the union of the overlays`(longitudes: [CLLocationDegrees]) throws {
            let circles: [any MKOverlay] = longitudes.map(circle)
            let rect = try #require(circles.boundingRect())

            #expect(MKMapRectEqualToRect(rect, circles.map(\.boundingMapRect).reduce(.null) { $0.union($1) }))
        }
    }
#endif
