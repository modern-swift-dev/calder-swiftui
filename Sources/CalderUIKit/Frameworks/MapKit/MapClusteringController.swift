#if canImport(Darwin)
    #if canImport(MapKit) && canImport(UIKit) && !os(watchOS)

        import CalderStdLib
        import Foundation
        import MapKit
        import os
        import UIKit

        /**
         * Protocol for clusters
         */
        @MainActor public protocol MapCluster: MKAnnotation {

            /// A unique identifier for the cluster.
            var id: String { get }
            /// The array of `MapClusterable` annotations contained within this cluster.
            var annotations: [any MapClusterable] { get }
            /// The number of annotations currently in the cluster.
            var annotationCount: Int { get }

            /// Adds a new `MapClusterable` annotation to the cluster.
            /// - Parameter annotation: The new annotation to add.
            func add(annotation: any MapClusterable)

            /// Removes an annotation from the cluster.
            /// - Parameter annotation: The annotation to remove.
            /// - Returns: `true` if the annotation was successfully removed, `false` otherwise.
            @discardableResult func remove(annotation: any MapClusterable) -> Bool

            /// Replaces all existing annotations in the cluster with a new set of annotations.
            /// - Parameter annotations: The new array of `MapClusterable` annotations.
            func replace(annotations: [any MapClusterable])

            /// Invoked by the `MapClusteringController` to update the cluster's visual representation (e.g., title/subtitle).
            func update()

            /// Updates an existing annotation within the cluster with new data.
            /// The update is based on matching `id` and type.
            /// - Parameter annotation: The `MapClusterable` annotation with updated values.
            /// - Returns: `true` if the annotation was successfully updated, `false` otherwise.
            @discardableResult func update(annotation: any MapClusterable) -> Bool

        }

        /**
         Protocol to implement for all clusterable
         */
        @MainActor public protocol MapClusterable: MKAnnotation {

            /// A unique identifier for the clusterable annotation.
            var id: String { get }

            /// Updates the `MapClusterable` with the latest data.
            /// The update occurs only if the `id` and type match.
            /// - Parameter value: The `MapClusterable` instance containing the latest data.
            /// - Returns: `true` if the annotation was successfully updated, `false` otherwise.
            @discardableResult func update(value: any MapClusterable) -> Bool

            /// Creates a new empty cluster for clusterization purposes.
            /// - Parameter center: The `CLLocationCoordinate2D` for the new cluster's center.
            /// - Returns: A new empty `MapCluster` instance.
            func newCluster(center: CLLocationCoordinate2D) -> any MapCluster
        }

        /// A class to help with the clustering of annotations
        @MainActor open class MapClusteringController {

            /// Defines the mode for exploding (retrieving) clusterable annotations.
            public enum ExplodingMode {
                /// Return only individual, non-clustered annotations.
                case clusterable
                /// Return only the annotations inside the clusters. For the cluster objects, use ``MapClusteringController/clusters()``.
                case clustered
                /// Return both individual and clustered annotations (with clustered annotations' internal members included).
                case both
            }

            /// Minimal Longitude Delta to consider for clusterization
            let minLongitudeDeltaToCluster: CLLocationDegrees

            /// The clustering radius, as a fraction of the map's visible longitude span.
            fileprivate let clusterSize: CLLocationDegrees

            /// The change of the longitude span that a zoom needs to re-cluster, as a fraction of the current span
            fileprivate let longitudeDeltaDiffToleranceFactor: CLLocationDegrees

            /// The map view
            private weak var map: any MapClusteringMap?

            /// The Last Delta of the map
            fileprivate var lastLongitudeDeltaUsedForClustering: CLLocationDegrees = 0.0

            /// The threshold last passed to `clusterize`, for the passes that a zoom starts.
            private var clusterOnlyIfMoreThan = 20

            /// The number of region changes so far, which tells whether one is the latest.
            private var regionChangeCount = 0

            /// The serial q
            private lazy var serialQ = AsyncOperationSerialQueue()

            /// Initializer methods
            /// - parameter mapView: The Map
            /// - parameter clusterSize: The clustering radius, as a fraction of the map's visible longitude span: with
            ///   `0.1`, annotations up to 1 degree apart form a cluster when the map shows 10 degrees. The default is
            ///   about `0.025`, or `0.05` when both size classes are regular.
            /// - parameter longitudeDeltaDiffToleranceFactor: How much the visible longitude span has to change for a
            ///   zoom to re-cluster, as a fraction of the current span.
            /// - parameter minLongitudeDeltaToCluster: The visible longitude span, in degrees, at and below which
            ///   there are no clusters. The default is about `0.025`, or `0.05` when both size classes are regular.
            public init(
                mapView: MKMapView,
                clusterSize: CLLocationDegrees? = nil,
                longitudeDeltaDiffToleranceFactor: CLLocationDegrees = 0.015,
                minLongitudeDeltaToCluster: CLLocationDegrees? = nil
            ) {
                map = mapView
                self.minLongitudeDeltaToCluster = minLongitudeDeltaToCluster ?? Self.getMinLongitudeDeltaToCluster(mapView)
                self.longitudeDeltaDiffToleranceFactor = longitudeDeltaDiffToleranceFactor
                self.clusterSize = clusterSize ?? Self.getDefaultClusterSize(mapView)
            }

            /// Creates a controller, ignoring `batchSize`.
            /// - Parameters:
            ///   - mapView: The map.
            ///   - clusterSize: The clustering radius, as a fraction of the map's visible longitude span.
            ///   - longitudeDeltaDiffToleranceFactor: How much the visible longitude span has to change for a zoom to
            ///     re-cluster, as a fraction of the current span.
            ///   - minLongitudeDeltaToCluster: The visible longitude span, in degrees, at and below which there are no
            ///     clusters.
            ///   - batchSize: Ignored.
            @available(*, deprecated, message: "batchSize never had an effect. Remove the argument.")
            public convenience init(
                mapView: MKMapView,
                clusterSize: CLLocationDegrees? = nil,
                longitudeDeltaDiffToleranceFactor: CLLocationDegrees = 0.015,
                minLongitudeDeltaToCluster: CLLocationDegrees? = nil,
                batchSize _: Int
            ) {
                self.init(
                    mapView: mapView,
                    clusterSize: clusterSize,
                    longitudeDeltaDiffToleranceFactor: longitudeDeltaDiffToleranceFactor,
                    minLongitudeDeltaToCluster: minLongitudeDeltaToCluster
                )
            }

            init(
                map: any MapClusteringMap,
                clusterSize: CLLocationDegrees,
                minLongitudeDeltaToCluster: CLLocationDegrees,
                longitudeDeltaDiffToleranceFactor: CLLocationDegrees = 0.015
            ) {
                self.map = map
                self.clusterSize = clusterSize
                self.minLongitudeDeltaToCluster = minLongitudeDeltaToCluster
                self.longitudeDeltaDiffToleranceFactor = longitudeDeltaDiffToleranceFactor
            }

            /// Returns the default clustering radius, as a fraction of the map's visible longitude span.
            class func getDefaultClusterSize(_ view: MKMapView) -> CLLocationDegrees {
                let sizeClasses = (view.traitCollection.horizontalSizeClass, view.traitCollection.verticalSizeClass)
                switch sizeClasses {
                    case (.compact, .compact):
                        return 2750.metersToDegrees
                    case (.compact, .regular):
                        return 2750.metersToDegrees
                    case (.regular, .compact):
                        return 2750.metersToDegrees
                    case (.regular, .regular):
                        return 5500.metersToDegrees
                    default:
                        return 2750.metersToDegrees
                }
            }

            /// Return the minimal longitude delta in degrees
            class func getMinLongitudeDeltaToCluster(_ view: MKMapView) -> CLLocationDegrees {
                let sizeClasses = (view.traitCollection.horizontalSizeClass, view.traitCollection.verticalSizeClass)
                switch sizeClasses {
                    case (.compact, .compact):
                        return 2750.metersToDegrees
                    case (.compact, .regular):
                        return 2750.metersToDegrees
                    case (.regular, .compact):
                        return 2750.metersToDegrees
                    case (.regular, .regular):
                        return 5500.metersToDegrees
                    default:
                        return 2750.metersToDegrees
                }
            }

            /// Returns a list of `MapClusterable` annotations currently displayed on the map, on their own or in a cluster.
            /// - Parameter mode: Whether to include the annotations outside clusters (`.clusterable`), those inside
            ///   clusters (`.clustered`), or both. Defaults to `.clusterable`.
            /// - Returns: An array of `MapClusterable` annotations. It never contains the clusters themselves, which
            ///   ``clusters()`` returns.
            public func clusterables(mode: ExplodingMode = .clusterable) -> [any MapClusterable] {
                var clusterables = [any MapClusterable]()
                if let map {
                    for annotation in map.annotations {

                        if let clusterable = annotation as? (any MapClusterable), mode == .clusterable || mode == .both {
                            clusterables.append(clusterable)
                        }

                        if let cluster = annotation as? (any MapCluster), mode == .clustered || mode == .both {
                            for clusterable in cluster.annotations {
                                clusterables.append(clusterable)
                            }
                        }
                    }
                }
                return clusterables
            }

            /// Returns a list of `MapCluster` objects (clusters) currently displayed on the map.
            /// - Returns: An array of `MapCluster` objects.
            public func clusters() -> [any MapCluster] {
                var clusters = [any MapCluster]()
                if let map {
                    for annotation in map.annotations {
                        if let cluster = annotation as? any MapCluster {
                            clusters.append(cluster)
                        }
                    }
                }
                return clusters
            }

            /// Callback for when the MapView's region changes.
            ///
            /// Re-clusters with the `clusterOnlyIfMoreThan` last passed to `clusterize`, when the visible longitude
            /// span has changed by more than the tolerance factor times the current span, or has crossed
            /// `minLongitudeDeltaToCluster`.
            ///
            /// While several region changes wait for an earlier request, only the last one re-clusters.
            /// - Parameter completion: An optional closure called exactly once, on the main actor, after the
            ///   clustering process completes or, when no re-clustering is needed, after all previously submitted
            ///   requests complete.
            public func mapViewRegionDidChange(completion: (() -> Void)?) {
                regionChangeCount += 1
                let regionChange = regionChangeCount

                serialQ.enqueue { [weak self] in
                    defer {
                        completion?()
                    }

                    // Prevent re-clustering when a newer region change is waiting, and on a simple map view pan
                    guard let self, regionChange == self.regionChangeCount,
                          let map = self.map, self.needsClustering(longitudeDelta: map.region.span.longitudeDelta) else {
                        return
                    }
                    self.cluster(newAnnotations: [], removedAnnotations: [], clusterOnlyIfMoreThan: self.clusterOnlyIfMoreThan)
                }
            }

            private func needsClustering(longitudeDelta: CLLocationDegrees) -> Bool {
                let last = lastLongitudeDeltaUsedForClustering
                return (last > minLongitudeDeltaToCluster) != (longitudeDelta > minLongitudeDeltaToCluster)
                    || abs(last - longitudeDelta) > longitudeDelta * longitudeDeltaDiffToleranceFactor
            }

            /// Performs the clustering logic on the map.
            /// Requests execute in submission order on the main actor, including their state updates.
            ///
            /// Annotations that are already displayed, and clusters whose members and coordinate haven't changed, stay
            /// on the map untouched, so they stay selected. The map can be off screen.
            /// - Parameters:
            ///   - newAnnotations: An array of new `MapClusterable` annotations to add to the map. Defaults to an empty array.
            ///   - removedAnnotations: An array of `MapClusterable` annotations to remove from the map, matched by `id`. Defaults to an empty array.
            ///   - clusterOnlyIfMoreThan: Clustering only starts when there are more clusterable annotations than this. Defaults to 20.
            ///     It also applies when ``mapViewRegionDidChange(completion:)`` re-clusters after this call.
            ///   - completion: An optional closure called exactly once, on the main actor, after the clustering process
            ///     completes. It is also called when the request has nothing to do, such as when the map has been
            ///     released, or when there are no annotations to cluster.
            public func clusterize(
                newAnnotations: [any MapClusterable] = [any MapClusterable](),
                removedAnnotations: [any MapClusterable] = [any MapClusterable](),
                clusterOnlyIfMoreThan: Int = 20,
                completion: (() -> Void)?
            ) {
                self.clusterOnlyIfMoreThan = clusterOnlyIfMoreThan

                serialQ.enqueue { [weak self] in
                    self?.cluster(
                        newAnnotations: newAnnotations,
                        removedAnnotations: removedAnnotations,
                        clusterOnlyIfMoreThan: clusterOnlyIfMoreThan
                    )
                    completion?()
                }
            }

            /// Runs one clustering pass.
            private func cluster(
                newAnnotations: [any MapClusterable],
                removedAnnotations: [any MapClusterable],
                clusterOnlyIfMoreThan: Int
            ) {
                guard let map else {
                    return
                }

                // --- --- --- --- --- --- --- --- --- --- --- --- --- --- --- ---
                // Step 1 - Extract the current MapView state (Thread-bound to the main-thread)
                // --- --- --- --- --- --- --- --- --- --- --- --- --- --- --- ---
                var allClusterables = clusterables(mode: .both).hashMap { ($0.id, $0) }
                let previousClusters = clusters()
                var allRemoved: [any MKAnnotation] = previousClusters

                guard !allClusterables.isEmpty || !newAnnotations.isEmpty || !removedAnnotations.isEmpty else {
                    return
                }

                let longitudeDelta = map.region.span.longitudeDelta
                let minDelta = minLongitudeDeltaToCluster
                let radius = longitudeDelta * clusterSize

                for removedAnnotation in removedAnnotations {
                    // The map removes annotations by identity, so remove the displayed instance with this ID too.
                    if let displayed = allClusterables.removeValue(forKey: removedAnnotation.id) {
                        allRemoved.append(displayed)
                    }
                    allRemoved.append(removedAnnotation)
                }

                for newAnnotation in newAnnotations {
                    if let previous = allClusterables[newAnnotation.id] {
                        allRemoved.append(previous)
                    }
                    allClusterables[newAnnotation.id] = newAnnotation
                }

                var newClusters = [any MapCluster]()
                if allClusterables.count > clusterOnlyIfMoreThan {
                    resolveClusters(
                        clusterables: &allClusterables,
                        removed: &allRemoved,
                        newClusters: &newClusters,
                        previousClusters: previousClusters,
                        longitudeDelta: longitudeDelta,
                        minDelta: minDelta,
                        radius: radius
                    )
                }

                // Removing an annotation deselects it, even when it's added again, so only apply the differences.
                let annotations: [any MKAnnotation] = Array(allClusterables.values) + newClusters
                let kept = Set(annotations.map { ObjectIdentifier($0) })
                let displayed = Set(map.annotations.map { ObjectIdentifier($0) })
                map.removeAnnotations(allRemoved.filter { !kept.contains(ObjectIdentifier($0)) })
                map.addAnnotations(annotations.filter { !displayed.contains(ObjectIdentifier($0)) })
                lastLongitudeDeltaUsedForClustering = longitudeDelta
            }

            /// Orders coordinates by latitude, then by longitude, as a strict weak ordering.
            /// - Parameters:
            ///   - lhs: The first coordinate.
            ///   - rhs: The second coordinate.
            /// - Returns: `true` if `lhs` sorts before `rhs`; `false` for equal coordinates.
            static func isOrderedBefore(_ lhs: CLLocationCoordinate2D, _ rhs: CLLocationCoordinate2D) -> Bool {
                (lhs.latitude, lhs.longitude) < (rhs.latitude, rhs.longitude)
            }

            /// Resolves and creates new clusters from a given set of clusterable annotations.
            /// This method is designed to be called internally during the clustering process.
            /// - Parameters:
            ///   - clusterables: An in-out dictionary of `MapClusterable` annotations, which will be modified as annotations are moved into clusters.
            ///   - removed: An in-out array of `MKAnnotation` objects that will be removed from the map (includes original clustered annotations).
            ///   - newClusters: An in-out array where the resulting `MapCluster` objects will be appended.
            ///   - previousClusters: The clusters on the map, reused when their members and coordinate haven't changed.
            ///   - longitudeDelta: The current longitude delta of the map region.
            ///   - minDelta: The minimum longitude delta at which clustering should occur.
            ///   - radius: The clustering radius in degrees.
            fileprivate func resolveClusters(
                clusterables: inout [String: any MapClusterable],
                removed: inout [any MKAnnotation],
                newClusters: inout [any MapCluster],
                previousClusters: [any MapCluster],
                longitudeDelta: CLLocationDegrees,
                minDelta: CLLocationDegrees,
                radius: CLLocationDegrees
            ) {

                // Step 1: If the zoom level is too narrow, no clustering to be had.
                // we will remove all clusters
                guard longitudeDelta > minDelta else {
                    return
                }

                // Step 2: Build the full clusterable arrays, and sort according to lat/lon
                var allClusterables = [any MapClusterable]()
                allClusterables.append(contentsOf: clusterables.values)
                allClusterables.sort { Self.isOrderedBefore($0.coordinate, $1.coordinate) }

                // Step 3: Compute all the candidate  clusters.
                var candidateClusters = [any MapCluster]()
                var grid = ClusterGrid(radius: radius)
                for candidate in allClusterables {
                    let index: Int
                    if let existing = grid.firstCluster(near: candidate.coordinate) {
                        index = existing
                    } else {
                        // If the annotation is not in a Cluster make it to a new one
                        index = candidateClusters.count
                        candidateClusters.append(candidate.newCluster(center: candidate.coordinate))
                    }
                    candidateClusters[index].add(annotation: candidate)
                    // A cluster can move when it gets an annotation.
                    grid.place(index, at: candidateClusters[index].coordinate)
                }

                // Step 4: Filter out all candidate clusters with 1 annotation or less.
                // Remove

                let previousByMembers = Dictionary(previousClusters.map { (Self.members(of: $0), $0) }) { first, _ in first }
                for candidateCluster in candidateClusters where candidateCluster.annotationCount > 1 {
                    for ann in candidateCluster.annotations {
                        clusterables.removeValue(forKey: ann.id)
                        removed.append(ann)
                    }
                    candidateCluster.update()

                    if let previous = previousByMembers[Self.members(of: candidateCluster)] {
                        previous.update()
                        if previous.latitude == candidateCluster.latitude, previous.longitude == candidateCluster.longitude {
                            newClusters.append(previous)
                            continue
                        }
                    }
                    newClusters.append(candidateCluster)
                }
            }

            private static func members(of cluster: any MapCluster) -> Set<ObjectIdentifier> {
                Set(cluster.annotations.map { ObjectIdentifier($0) })
            }
        }
    #endif

#endif
