#if canImport(MapKit)
    import CalderUIKit
    import CoreLocation
    import Foundation
    import MapKit
    import Testing

    struct MKCoordinateRegionExtTests {

        // MARK: - Init with distance Tests

        @Test func `init center and distance`() {
            let center = CLLocationCoordinate2D(40.7128, -74.0060)
            let region = MKCoordinateRegion(center: center, distance: 10000)

            #expect(abs(region.center.latitude - 40.7128) < 0.0001)
            #expect(abs(region.center.longitude - -74.0060) < 0.0001)
            #expect(region.span.latitudeDelta > 0)
            #expect(region.span.longitudeDelta > 0)
        }

        @Test func `init small distance`() {
            let center = CLLocationCoordinate2D(51.5074, -0.1278)
            let region = MKCoordinateRegion(center: center, distance: 100)

            #expect(region.span.latitudeDelta > 0)
            #expect(region.span.longitudeDelta > 0)
        }

        @Test func `init large distance`() {
            let center = CLLocationCoordinate2D(35.6762, 139.6503)
            let region = MKCoordinateRegion(center: center, distance: 100_000)

            #expect(region.span.latitudeDelta > 0)
            #expect(region.span.longitudeDelta > 0)
        }

        // MARK: - Sequence<CLLocationCoordinate2D> coordinateRegion Tests

        @Test func `coordinate region single coordinate`() {
            let coords = [CLLocationCoordinate2D(40.0, -100.0)]
            let region = coords.coordinateRegion()

            #expect(abs(region.center.latitude - 40.0) < 0.0001)
            #expect(abs(region.center.longitude - -100.0) < 0.0001)
        }

        @Test func `coordinate region two coordinates`() {
            let coords = [
                CLLocationCoordinate2D(40.0, -100.0),
                CLLocationCoordinate2D(42.0, -98.0)
            ]
            let region = coords.coordinateRegion()

            #expect(abs(region.center.latitude - 41.0) < 0.0001)
            #expect(abs(region.center.longitude - -99.0) < 0.0001)
        }

        @Test func `coordinate region with padding`() {
            let coords = [
                CLLocationCoordinate2D(40.0, -100.0),
                CLLocationCoordinate2D(42.0, -98.0)
            ]
            let regionWithPadding = coords.coordinateRegion(padding: 1000)
            let regionWithoutPadding = coords.coordinateRegion(padding: 0)

            // Region with padding should have larger span
            #expect(regionWithPadding.span.latitudeDelta >= regionWithoutPadding.span.latitudeDelta)
        }

        @Test func `coordinate region multiple coordinates`() {
            let coords = [
                CLLocationCoordinate2D(50.0, -110.0),
                CLLocationCoordinate2D(50.0, -90.0),
                CLLocationCoordinate2D(30.0, -110.0),
                CLLocationCoordinate2D(30.0, -90.0)
            ]
            let region = coords.coordinateRegion()

            #expect(abs(region.center.latitude - 40.0) < 0.0001)
            #expect(abs(region.center.longitude - -100.0) < 0.0001)
        }

        @Test func `coordinate region spans map to their axes`() {
            let coords = [
                CLLocationCoordinate2D(-1.0, -5.0),
                CLLocationCoordinate2D(1.0, 5.0)
            ]
            let region = coords.coordinateRegion()

            #expect(abs(region.span.latitudeDelta - 2.0) < 0.0001)
            #expect(abs(region.span.longitudeDelta - 10.0) < 0.0001)
        }

        @Test func `coordinate region padding is added to each axis`() {
            let coords = [
                CLLocationCoordinate2D(-1.0, -5.0),
                CLLocationCoordinate2D(1.0, 5.0)
            ]
            let region = coords.coordinateRegion(padding: 1000)

            // 1 km is about 0.009 degrees of latitude, and of longitude at the equator.
            #expect(abs(region.span.latitudeDelta - 2.009) < 0.001)
            #expect(abs(region.span.longitudeDelta - 10.009) < 0.001)
        }

        @Test func `coordinate region of empty sequence is the default region`() {
            let region = [CLLocationCoordinate2D]().coordinateRegion()

            #expect(region.center.latitude == 0)
            #expect(region.center.longitude == 0)
            #expect(region.span.latitudeDelta == 0)
            #expect(region.span.longitudeDelta == 0)
        }

        @Test func `coordinate region across the antimeridian uses the smallest span`() {
            let coords = [
                CLLocationCoordinate2D(10.0, 179.0),
                CLLocationCoordinate2D(20.0, -179.0)
            ]
            let region = coords.coordinateRegion()

            #expect(abs(region.span.longitudeDelta - 2.0) < 0.0001)
            #expect(abs(abs(region.center.longitude) - 180.0) < 0.0001)
            #expect(abs(region.center.latitude - 15.0) < 0.0001)
            #expect(abs(region.span.latitudeDelta - 10.0) < 0.0001)
        }

        @Test func `coordinate region across the antimeridian with several points`() {
            let coords = [
                CLLocationCoordinate2D(0.0, 170.0),
                CLLocationCoordinate2D(0.0, -175.0),
                CLLocationCoordinate2D(0.0, 178.0)
            ]
            let region = coords.coordinateRegion()

            #expect(abs(region.span.longitudeDelta - 15.0) < 0.0001)
            #expect(abs(region.center.longitude - 177.5) < 0.0001)
        }

        @Test func `coordinate region spans the smallest arc covering all longitudes`() {
            let coords = [
                CLLocationCoordinate2D(0.0, -170.0),
                CLLocationCoordinate2D(0.0, 170.0),
                CLLocationCoordinate2D(0.0, 0.0)
            ]
            let region = coords.coordinateRegion()

            // The largest gap is 170 degrees (between -170 and 0), so the smallest arc covering all points is 190 degrees.
            #expect(abs(region.span.longitudeDelta - 190.0) < 0.0001)
        }

        @Test func `coordinate region clamps padded spans to valid limits`() {
            let coords = [
                CLLocationCoordinate2D(-89.0, 0.0),
                CLLocationCoordinate2D(89.0, 179.0)
            ]
            let region = coords.coordinateRegion(padding: 20_000_000)

            #expect(region.span.latitudeDelta <= 180.0)
            #expect(region.span.longitudeDelta <= 360.0)
            #expect(region.center.latitude - region.span.latitudeDelta / 2 >= -90.0)
            #expect(region.center.latitude + region.span.latitudeDelta / 2 <= 90.0)
            #expect(CLLocationCoordinate2DIsValid(region.center))
        }

        @Test func `coordinate region padding near a pole stays within the latitude limits`() {
            let coords = [CLLocationCoordinate2D(89.9, 10.0)]
            let region = coords.coordinateRegion(padding: 500_000)

            #expect(region.center.latitude + region.span.latitudeDelta / 2 <= 90.0 + 1e-9)
            #expect(region.span.longitudeDelta <= 360.0)
            #expect(region.span.longitudeDelta.isFinite)
        }

        @Test(arguments: [
            kCLLocationCoordinate2DInvalid,
            CLLocationCoordinate2D(latitude: .nan, longitude: .nan),
            CLLocationCoordinate2D(latitude: 45.0, longitude: .nan)
        ])
        func `coordinate region skips an invalid coordinate`(invalid: CLLocationCoordinate2D) {
            let region = [
                CLLocationCoordinate2D(40.0, -100.0),
                invalid,
                CLLocationCoordinate2D(42.0, -98.0)
            ].coordinateRegion()

            #expect(abs(region.center.latitude - 41.0) < 0.0001)
            #expect(abs(region.center.longitude - -99.0) < 0.0001)
            #expect(abs(region.span.latitudeDelta - 2.0) < 0.0001)
            #expect(abs(region.span.longitudeDelta - 2.0) < 0.0001)
        }

        @Test func `coordinate region of only invalid coordinates is the default region`() {
            let region = [kCLLocationCoordinate2DInvalid].coordinateRegion(padding: 100)

            #expect(region.center.latitude == 0)
            #expect(region.center.longitude == 0)
            #expect(region.span.latitudeDelta == 0)
            #expect(region.span.longitudeDelta == 0)
        }

        // MARK: - Sequence<CLLocation> coordinateRegion Tests

        @Test func `coordinate region locations`() {
            let locations = [
                CLLocation(latitude: 40.0, longitude: -100.0),
                CLLocation(latitude: 42.0, longitude: -98.0)
            ]
            let region = locations.coordinateRegion()

            #expect(abs(region.center.latitude - 41.0) < 0.0001)
            #expect(abs(region.center.longitude - -99.0) < 0.0001)
        }

        @Test func `coordinate region locations with padding`() {
            let locations = [
                CLLocation(latitude: 40.0, longitude: -100.0),
                CLLocation(latitude: 42.0, longitude: -98.0)
            ]
            let region = locations.coordinateRegion(padding: 5000)

            #expect(region.span.latitudeDelta > 0)
            #expect(region.span.longitudeDelta > 0)
        }
    }
#endif
