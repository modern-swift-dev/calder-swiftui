#if canImport(MapKit) && canImport(UIKit) && !os(watchOS)
    @testable import CalderUIKit
    import CoreLocation
    import MapKit
    import Testing
    import UIKit

    @Suite(.timeLimit(.minutes(1)))
    @MainActor struct MapClusteringControllerTests {
        private final class TestMap: MapClusteringMap {
            var annotations: [any MKAnnotation] = []
            var region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 45, longitude: -73),
                span: MKCoordinateSpan(latitudeDelta: 1, longitudeDelta: 1)
            )

            func addAnnotations(_ annotations: [any MKAnnotation]) {
                for annotation in annotations where !self.annotations.contains(where: { $0 === annotation }) {
                    self.annotations.append(annotation)
                }
            }

            func removeAnnotations(_ annotations: [any MKAnnotation]) {
                self.annotations.removeAll { current in annotations.contains { $0 === current } }
            }
        }

        private final class Annotation: NSObject, MapClusterable {
            let id: String
            nonisolated let coordinate: CLLocationCoordinate2D

            init(id: String, latitude: Double = 45) {
                self.id = id
                coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: -73)
            }

            func update(value: any MapClusterable) -> Bool {
                false
            }

            func newCluster(center: CLLocationCoordinate2D) -> any MapCluster {
                Cluster(center: center)
            }
        }

        private final class Cluster: NSObject, MapCluster {
            let id = UUID().uuidString
            nonisolated let coordinate: CLLocationCoordinate2D
            var annotations: [any MapClusterable] = []
            var annotationCount: Int {
                annotations.count
            }

            init(center: CLLocationCoordinate2D) {
                coordinate = center
            }

            func add(annotation: any MapClusterable) {
                annotations.append(annotation)
            }

            func remove(annotation: any MapClusterable) -> Bool {
                let previous = annotations.count
                annotations.removeAll { $0.id == annotation.id }
                return annotations.count != previous
            }

            func replace(annotations: [any MapClusterable]) {
                self.annotations = annotations
            }

            func update() {}
            func update(annotation: any MapClusterable) -> Bool {
                false
            }
        }

        private func controllerWithReleasedMap() -> MapClusteringController {
            let map = TestMap()
            return MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
        }

        @Test func `queued removal is visible to the following clustering request`() async {
            let map = TestMap()
            let removed = Annotation(id: "removed")
            let retained = Annotation(id: "retained")
            map.annotations = [removed, retained]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            var completed: [Int] = []

            await withCheckedContinuation { continuation in
                controller.clusterize(removedAnnotations: [removed]) { completed.append(1) }
                controller.clusterize {
                    completed.append(2)
                    continuation.resume()
                }
            }

            #expect(completed == [1, 2])
            #expect(controller.clusterables(mode: .both).map(\.id) == ["retained"])
        }

        @Test func `removing an annotation removes the displayed instance with the same id`() async {
            let map = TestMap()
            map.annotations = [Annotation(id: "removed"), Annotation(id: "retained")]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)

            await withCheckedContinuation { continuation in
                controller.clusterize(removedAnnotations: [Annotation(id: "removed")]) { continuation.resume() }
            }

            #expect(controller.clusterables(mode: .both).map(\.id) == ["retained"])
        }

        @Test func `back to back clustering replaces previously generated clusters`() async {
            let map = TestMap()
            map.annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 45.001)]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)

            await withCheckedContinuation { continuation in
                controller.clusterize(clusterOnlyIfMoreThan: 1, completion: nil)
                controller.clusterize(clusterOnlyIfMoreThan: 1) { continuation.resume() }
            }

            #expect(controller.clusters().count == 1)
            #expect(Set(controller.clusterables(mode: .both).map(\.id)) == ["first", "second"])
        }

        @Test func `clustering with nothing to cluster calls completion once`() async {
            let map = TestMap()
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            var calls = 0

            await withCheckedContinuation { continuation in
                controller.clusterize { calls += 1 }
                controller.clusterize { continuation.resume() }
            }

            #expect(calls == 1)
        }

        @Test func `clustering a released map calls completion once`() async {
            let controller = controllerWithReleasedMap()
            var calls = 0

            await withCheckedContinuation { continuation in
                controller.clusterize { calls += 1 }
                controller.clusterize { continuation.resume() }
            }

            #expect(calls == 1)
        }

        @Test func `region change without a significant zoom calls completion once`() async {
            let map = TestMap()
            map.annotations = [Annotation(id: "first")]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            await withCheckedContinuation { continuation in
                controller.clusterize { continuation.resume() }
            }
            var calls = 0

            // The span is unchanged since the last clustering, so the change does not re-cluster.
            await withCheckedContinuation { continuation in
                controller.mapViewRegionDidChange { calls += 1 }
                controller.clusterize { continuation.resume() }
            }

            #expect(calls == 1)
        }

        @Test func `region change on a released map calls completion once`() async {
            let controller = controllerWithReleasedMap()
            var calls = 0

            await withCheckedContinuation { continuation in
                controller.mapViewRegionDidChange { calls += 1 }
                controller.clusterize { continuation.resume() }
            }

            #expect(calls == 1)
        }

        @Test func `coordinate ordering is a strict weak ordering`() {
            let coordinate = CLLocationCoordinate2D(latitude: 45, longitude: -73)
            let sameCoordinate = CLLocationCoordinate2D(latitude: 45, longitude: -73)
            let east = CLLocationCoordinate2D(latitude: 45, longitude: -72)
            let north = CLLocationCoordinate2D(latitude: 46, longitude: -74)

            #expect(!MapClusteringController.isOrderedBefore(coordinate, sameCoordinate))
            #expect(!MapClusteringController.isOrderedBefore(sameCoordinate, coordinate))
            #expect(MapClusteringController.isOrderedBefore(coordinate, east))
            #expect(!MapClusteringController.isOrderedBefore(east, coordinate))
            #expect(MapClusteringController.isOrderedBefore(east, north))
            #expect(!MapClusteringController.isOrderedBefore(north, east))
        }

        @Test func `public initializer honors the supplied minimum longitude delta`() {
            let map = MKMapView(frame: .zero)
            defer {
                map.showsUserLocation = false
                map.delegate = nil
                map.removeFromSuperview()
            }
            let controller = MapClusteringController(mapView: map, minLongitudeDeltaToCluster: 2)

            #expect(controller.minLongitudeDeltaToCluster == 2)
        }

        @Test func `minimum longitude delta prevents clustering below the configured threshold`() async {
            let map = TestMap()
            map.annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 45.001)]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 2)

            await withCheckedContinuation { continuation in
                controller.clusterize(clusterOnlyIfMoreThan: 1) { continuation.resume() }
            }

            #expect(controller.clusters().isEmpty)
            #expect(controller.clusterables().count == 2)
        }

        @Test func `clustering needs more annotations than clusterOnlyIfMoreThan`() async {
            let annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 45.001)]

            let atThreshold = TestMap()
            atThreshold.annotations = annotations
            let atThresholdController = MapClusteringController(map: atThreshold, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            await withCheckedContinuation { continuation in
                atThresholdController.clusterize(clusterOnlyIfMoreThan: 2) { continuation.resume() }
            }
            #expect(atThresholdController.clusters().isEmpty)

            let aboveThreshold = TestMap()
            aboveThreshold.annotations = annotations
            let aboveThresholdController = MapClusteringController(map: aboveThreshold, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            await withCheckedContinuation { continuation in
                aboveThresholdController.clusterize(clusterOnlyIfMoreThan: 1) { continuation.resume() }
            }
            #expect(aboveThresholdController.clusters().count == 1)
        }

        // MARK: - Zooming

        private func clusterize(_ controller: MapClusteringController, clusterOnlyIfMoreThan: Int) async {
            await withCheckedContinuation { continuation in
                controller.clusterize(clusterOnlyIfMoreThan: clusterOnlyIfMoreThan) { continuation.resume() }
            }
        }

        private func zoom(_ map: TestMap, to longitudeDelta: CLLocationDegrees, _ controller: MapClusteringController) async {
            map.region.span.longitudeDelta = longitudeDelta
            await withCheckedContinuation { continuation in
                controller.mapViewRegionDidChange { continuation.resume() }
            }
        }

        @Test func `zooming keeps clusters of fewer annotations than the default threshold`() async {
            let map = TestMap()
            map.annotations = (0 ..< 10).map { Annotation(id: "\($0)", latitude: 45 + Double($0) * 0.0001) }
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            await clusterize(controller, clusterOnlyIfMoreThan: 5)
            #expect(controller.clusters().map(\.annotationCount) == [10])

            await zoom(map, to: 1.5, controller)

            #expect(controller.clusters().map(\.annotationCount) == [10])
            #expect(controller.clusterables().isEmpty)
        }

        @Test func `zooming doesn't cluster fewer annotations than the last threshold`() async {
            let map = TestMap()
            map.annotations = (0 ..< 25).map { Annotation(id: "\($0)", latitude: 45 + Double($0) * 0.0001) }
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            await clusterize(controller, clusterOnlyIfMoreThan: 5)
            await clusterize(controller, clusterOnlyIfMoreThan: 30)

            await zoom(map, to: 1.5, controller)

            #expect(controller.clusters().isEmpty)
            #expect(controller.clusterables().count == 25)
        }

        @Test(arguments: [(0.0247, 0.03, 0.0246), (0.005, 0.014, 0.0005), (0.02, 0.0201, 0.0199)])
        func `clusters break up when the span crosses the minimum`(
            minimum: CLLocationDegrees,
            from: CLLocationDegrees,
            to: CLLocationDegrees
        ) async {
            let map = TestMap()
            map.region.span.longitudeDelta = from
            map.annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 45.00001)]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: minimum)
            await clusterize(controller, clusterOnlyIfMoreThan: 1)
            #expect(controller.clusters().count == 1)

            await zoom(map, to: to, controller)

            #expect(controller.clusters().isEmpty)
            #expect(controller.clusterables().count == 2)

            await zoom(map, to: from, controller)

            #expect(controller.clusters().count == 1)
        }

        @Test func `a zoom re-clusters when it's large for the current span`() async {
            let map = TestMap()
            map.region.span.longitudeDelta = 0.1
            // Within a tenth of a span of 0.1 degrees, but not of 0.09 degrees.
            map.annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 45.0095)]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            await clusterize(controller, clusterOnlyIfMoreThan: 1)
            #expect(controller.clusters().count == 1)

            await zoom(map, to: 0.09, controller)

            #expect(controller.clusters().isEmpty)
        }

        @Test func `a zoom doesn't re-cluster when it's small for the current span`() async {
            let map = TestMap()
            map.region.span.longitudeDelta = 10
            // Within a tenth of a span of 10.1 degrees, but not of 10 degrees.
            map.annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 46.005)]
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            await clusterize(controller, clusterOnlyIfMoreThan: 1)

            await zoom(map, to: 10.1, controller)

            #expect(controller.clusters().isEmpty)
        }

        // MARK: - Selection and off-screen changes

        /// Runs a test with a map view in a window, showing about one degree, and a controller for it.
        private func withMapView(_ body: (MKMapView, MapClusteringController) async throws -> Void) async rethrows {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
            let map = MKMapView(frame: window.bounds)
            window.addSubview(map)
            window.isHidden = false
            map.setRegion(
                MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: 45, longitude: -73),
                    span: MKCoordinateSpan(latitudeDelta: 1, longitudeDelta: 1)
                ),
                animated: false
            )
            let controller = MapClusteringController(mapView: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0.001)
            try await body(map, controller)
            map.removeAnnotations(map.annotations)
            map.removeFromSuperview()
        }

        private func clusterize(
            _ controller: MapClusteringController,
            new: [Annotation] = [],
            removed: [Annotation] = [],
            clusterOnlyIfMoreThan: Int = 20
        ) async {
            await withCheckedContinuation { continuation in
                controller.clusterize(newAnnotations: new, removedAnnotations: removed, clusterOnlyIfMoreThan: clusterOnlyIfMoreThan) {
                    continuation.resume()
                }
            }
        }

        @Test func `submitting a displayed annotation again keeps it selected`() async throws {
            try await withMapView { map, controller in
                let annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 45.3)]
                await clusterize(controller, new: annotations)
                map.selectAnnotation(annotations[0], animated: false)
                try #require(map.selectedAnnotations.first === annotations[0])

                await clusterize(controller, new: annotations)

                #expect(map.selectedAnnotations.first === annotations[0])
                #expect(map.annotations.count == 2)
            }
        }

        @Test func `submitting another instance with the same id replaces the displayed one`() async {
            await withMapView { map, controller in
                await clusterize(controller, new: [Annotation(id: "first")])
                let replacement = Annotation(id: "first", latitude: 45.1)

                await clusterize(controller, new: [replacement])

                #expect(map.annotations.count == 1)
                #expect(map.annotations.first === replacement)
            }
        }

        @Test func `a cluster with the same members stays selected`() async throws {
            try await withMapView { map, controller in
                let annotations = [Annotation(id: "first"), Annotation(id: "second", latitude: 45.001)]
                await clusterize(controller, new: annotations, clusterOnlyIfMoreThan: 1)
                let cluster = try #require(controller.clusters().first)
                map.selectAnnotation(cluster, animated: false)
                try #require(map.selectedAnnotations.first === cluster)

                await clusterize(controller, clusterOnlyIfMoreThan: 1)
                await clusterize(controller, new: annotations, clusterOnlyIfMoreThan: 1)
                await clusterize(controller, new: [Annotation(id: "far", latitude: 45.4)], clusterOnlyIfMoreThan: 1)

                #expect(map.selectedAnnotations.first === cluster)
                #expect(controller.clusters().count == 1)
                #expect(controller.clusterables().map(\.id) == ["far"])
            }
        }

        @Test func `a cluster is replaced when its members change`() async throws {
            try await withMapView { _, controller in
                let annotations = ["first", "second", "third"].map { Annotation(id: $0) }
                await clusterize(controller, new: annotations, clusterOnlyIfMoreThan: 1)
                #expect(controller.clusters().map(\.annotationCount) == [3])

                await clusterize(controller, removed: [annotations[2]], clusterOnlyIfMoreThan: 1)
                #expect(controller.clusters().map(\.annotationCount) == [2])

                let replacement = Annotation(id: "second")
                await clusterize(controller, new: [replacement], clusterOnlyIfMoreThan: 1)
                let members = try #require(controller.clusters().first).annotations
                #expect(members.count == 2)
                #expect(members.contains { $0 === replacement })
            }
        }

        @Test func `changes submitted while the map is off screen are displayed when it returns`() async throws {
            try await withMapView { map, controller in
                let removed = Annotation(id: "removed")
                await clusterize(controller, new: [removed, Annotation(id: "retained", latitude: 45.1)])
                let window = try #require(map.superview)
                map.removeFromSuperview()

                await clusterize(controller, new: [Annotation(id: "added", latitude: 45.2)], removed: [removed])
                window.addSubview(map)

                #expect(Set(controller.clusterables().map(\.id)) == ["retained", "added"])
            }
        }

        // MARK: - Many annotations

        /// Counts the work of a clustering pass, without MapKit's own.
        @MainActor private final class Work {
            var passes = 0
            var clusterCoordinateReads = 0
        }

        private final class CountingMap: MapClusteringMap {
            private var displayed: [ObjectIdentifier: any MKAnnotation] = [:]
            var annotations: [any MKAnnotation] {
                Array(displayed.values)
            }

            var region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 45, longitude: -73),
                span: MKCoordinateSpan(latitudeDelta: 1, longitudeDelta: 1)
            )
            let work: Work

            init(work: Work) {
                self.work = work
            }

            func addAnnotations(_ annotations: [any MKAnnotation]) {
                work.passes += 1
                for annotation in annotations {
                    displayed[ObjectIdentifier(annotation)] = annotation
                }
            }

            func removeAnnotations(_ annotations: [any MKAnnotation]) {
                for annotation in annotations {
                    displayed[ObjectIdentifier(annotation)] = nil
                }
            }
        }

        private final class Place: NSObject, MapClusterable {
            let id: String
            nonisolated let coordinate: CLLocationCoordinate2D
            let work: Work

            init(id: String, coordinate: CLLocationCoordinate2D, work: Work) {
                self.id = id
                self.coordinate = coordinate
                self.work = work
            }

            func update(value: any MapClusterable) -> Bool {
                false
            }

            func newCluster(center: CLLocationCoordinate2D) -> any MapCluster {
                MeanCluster(center: center, work: work)
            }
        }

        /// A cluster that moves to the mean of its members' coordinates as they are added.
        private final class MeanCluster: NSObject, MapCluster {
            let id = UUID().uuidString
            private var mean: CLLocationCoordinate2D
            private let work: Work
            var annotations: [any MapClusterable] = []

            nonisolated var coordinate: CLLocationCoordinate2D {
                MainActor.assumeIsolated {
                    work.clusterCoordinateReads += 1
                    return mean
                }
            }

            var annotationCount: Int {
                annotations.count
            }

            init(center: CLLocationCoordinate2D, work: Work) {
                mean = center
                self.work = work
            }

            func add(annotation: any MapClusterable) {
                annotations.append(annotation)
                let count = Double(annotations.count)
                mean.latitude += (annotation.latitude - mean.latitude) / count
                mean.longitude += (annotation.longitude - mean.longitude) / count
            }

            func remove(annotation _: any MapClusterable) -> Bool {
                false
            }

            func replace(annotations: [any MapClusterable]) {
                self.annotations = annotations
            }

            func update() {}
            func update(annotation _: any MapClusterable) -> Bool {
                false
            }
        }

        /// Places spread evenly but irregularly over an area, the same ones each time.
        private func places(
            _ count: Int,
            latitudes: ClosedRange<Double>,
            longitudes: ClosedRange<Double>,
            work: Work
        ) -> [Place] {
            (0 ..< count).map { index in
                // The fractional parts of the multiples of these irrational numbers fill the unit square evenly.
                let x = (Double(index) * 0.754_877_666_246_692_7).truncatingRemainder(dividingBy: 1)
                let y = (Double(index) * 0.569_840_290_998_053_2).truncatingRemainder(dividingBy: 1)
                return Place(
                    id: "\(index)",
                    coordinate: CLLocationCoordinate2D(
                        latitude: latitudes.lowerBound + x * (latitudes.upperBound - latitudes.lowerBound),
                        longitude: longitudes.lowerBound + y * (longitudes.upperBound - longitudes.lowerBound)
                    ),
                    work: work
                )
            }
        }

        @Test func `the work of a pass grows in line with the number of annotations`() async {
            var reads: [Int] = []
            // Four times the annotations over four times the area, so the clusters are as dense.
            for (count, size) in [(1000, 4.0), (4000, 8.0)] {
                let work = Work()
                // The controller doesn't keep its map.
                let map = CountingMap(work: work)
                let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
                let new = places(count, latitudes: 40 ... 40 + size, longitudes: -80 ... -80 + size, work: work)
                await withCheckedContinuation { continuation in
                    controller.clusterize(newAnnotations: new) { continuation.resume() }
                }
                reads.append(work.clusterCoordinateReads)
                #expect(controller.clusters().count > 100)
                #expect(map.annotations.count < count)
            }

            // Four times the work, and some margin for the edges of the area. Comparing them all takes 16 times.
            #expect(reads[1] < reads[0] * 6)
        }

        /// Areas around the 180th meridian, and radii from much smaller than the area to larger than the globe.
        @Test(arguments: [170.0, -73.0], [0.1, 3, 50, 130, 200, 400])
        func `clusters match a comparison with every cluster`(west: CLLocationDegrees, radius: CLLocationDegrees) async {
            let work = Work()
            let map = CountingMap(work: work)
            let controller = MapClusteringController(map: map, clusterSize: radius, minLongitudeDeltaToCluster: 0)
            var new = places(400, latitudes: -80 ... 80, longitudes: west ... west + 20, work: work)
            // Longitudes past the 180th meridian start again at -180.
            new = new.map { place in
                Place(
                    id: place.id,
                    coordinate: CLLocationCoordinate2D(place.latitude, place.longitude > 180 ? place.longitude - 360 : place.longitude),
                    work: work
                )
            }

            var expected: [MeanCluster] = []
            for place in new.sorted(by: { ($0.latitude, $0.longitude) < ($1.latitude, $1.longitude) }) {
                let cluster = expected.first { place.coordinate.isNear($0.coordinate, threshold: radius) } ?? {
                    let cluster = MeanCluster(center: place.coordinate, work: work)
                    expected.append(cluster)
                    return cluster
                }()
                cluster.add(annotation: place)
            }

            await withCheckedContinuation { continuation in
                controller.clusterize(newAnnotations: new) { continuation.resume() }
            }

            #expect(
                Set(controller.clusters().map { Set($0.annotations.map(\.id)) })
                    == Set(expected.filter { $0.annotationCount > 1 }.map { Set($0.annotations.map(\.id)) })
            )
        }

        @Test func `clustering leaves an annotation with a NaN coordinate alone`() async {
            let map = TestMap()
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            let annotations = [Annotation(id: "first"), Annotation(id: "second"), Annotation(id: "invalid", latitude: .nan)]

            await clusterize(controller, new: annotations, clusterOnlyIfMoreThan: 1)

            #expect(controller.clusters().map(\.annotationCount) == [2])
            #expect(controller.clusterables().map(\.id) == ["invalid"])
        }

        @Test func `waiting region changes cluster once and call every completion`() async {
            let work = Work()
            let map = CountingMap(work: work)
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)
            let new = places(30, latitudes: 45 ... 45.01, longitudes: -73 ... -72.99, work: work)
            await withCheckedContinuation { continuation in
                controller.clusterize(newAnnotations: new) { continuation.resume() }
            }
            #expect(controller.clusters().count == 1)
            work.passes = 0
            var completed: [Int] = []

            await withCheckedContinuation { continuation in
                for (index, span) in [0.5, 0.2, 0.1, 0.05, 0.01].enumerated() {
                    map.region.span.longitudeDelta = span
                    controller.mapViewRegionDidChange {
                        completed.append(index)
                        if index == 4 {
                            continuation.resume()
                        }
                    }
                }
            }

            #expect(completed == [0, 1, 2, 3, 4])
            #expect(work.passes == 1)
            // The radius for the last span is 0.001 degrees.
            #expect(controller.clusters().count != 1)
        }

        @Test func `a region change doesn't skip the changes submitted before it`() async {
            let map = TestMap()
            let controller = MapClusteringController(map: map, clusterSize: 0.1, minLongitudeDeltaToCluster: 0)

            await withCheckedContinuation { continuation in
                controller.mapViewRegionDidChange(completion: nil)
                controller.clusterize(newAnnotations: [Annotation(id: "added")], completion: nil)
                map.region.span.longitudeDelta = 0.5
                controller.mapViewRegionDidChange { continuation.resume() }
            }

            #expect(controller.clusterables().map(\.id) == ["added"])
        }
    }
#endif
