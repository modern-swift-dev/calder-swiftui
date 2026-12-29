#if canImport(Darwin)
    import AVFoundation
    import CalderStdLib
    import Combine
    import Foundation

    #if os(iOS) || targetEnvironment(macCatalyst) || os(tvOS) || os(visionOS)
        import UIKit
    #endif

    #if canImport(AppKit) && !targetEnvironment(macCatalyst)
        import AppKit
    #endif

    public extension AVAsset {

        /// Error type for generating thumbnail out of a video
        enum ThumbnailError: Swift.Error {
            /// `AVAssetImageGenerator` reported an error, which is the associated value.
            case underlying(any Error)
            /// The generator returned neither an image nor an error.
            case failed
        }

        #if os(iOS) || targetEnvironment(macCatalyst) || os(tvOS) || os(visionOS)
            /// Generate a thumbnail out of a video
            ///
            /// Cancelling the task stops loading and decoding the video.
            /// - parameter url: The URL of the video
            /// - parameter time: The time for the shot. Usually 0. A time past the end of the video gives its last
            ///   frame, and another time without a frame gives a nearby one.
            /// - throws: A ``ThumbnailError`` if the video can't be read, or a `CancellationError` if the task is cancelled.
            /// - returns: A future UIImage
            static func thumbnail(url: URL, at time: CMTime = .zero) async throws -> UIImage {
                try await UIImage(cgImage: frame(of: url, at: time))
            }

            /// Generate a thumbnail out of a video
            ///
            /// Cancelling the task stops loading and decoding the video.
            /// - parameter url: The URL of the video
            /// - parameter time: The time for the shot. Usually 0. A time past the end of the video gives its last
            ///   frame, and another time without a frame gives a nearby one.
            /// - throws: A ``ThumbnailError`` if the video can't be read, or a `CancellationError` if the task is cancelled.
            /// - returns: A future with PNG Data
            static func thumbnailData(url: URL, at time: CMTime = .zero) async throws -> Data? {
                try await thumbnail(url: url, at: time).pngData()
            }

        #endif

        #if canImport(AppKit) && !targetEnvironment(macCatalyst)

            /// Generate a thumbnail out of a video
            ///
            /// Cancelling the task stops loading and decoding the video.
            /// - parameter url: The URL of the video
            /// - parameter time: The time for the shot. Usually 0. A time past the end of the video gives its last
            ///   frame, and another time without a frame gives a nearby one.
            /// - throws: A ``ThumbnailError`` if the video can't be read, or a `CancellationError` if the task is cancelled.
            /// - returns: A future with an NSImage
            static func thumbnail(url: URL, at time: CMTime = .zero) async throws -> NSImage {
                let image = try await frame(of: url, at: time)
                return NSImage(cgImage: image, size: NSSize(image.width.cgf, image.height.cgf))
            }

            /// Generate a thumbnail out of a video
            ///
            /// Cancelling the task stops loading and decoding the video.
            /// - parameter url: The URL of the video
            /// - parameter time: The time for the shot. Usually 0. A time past the end of the video gives its last
            ///   frame, and another time without a frame gives a nearby one.
            /// - throws: A ``ThumbnailError`` if the video can't be read, or a `CancellationError` if the task is cancelled.
            /// - returns: A future with an TIFF Data representation
            static func thumbnailData(url: URL, at time: CMTime = .zero) async throws -> Data? {
                try await thumbnail(url: url, at: time).tiffRepresentation
            }
        #endif

        #if !os(watchOS)
            /// Returns the frame of the video at `url` that is shown at `time`, the last one if the video ends before, or a nearby one.
            private static func frame(of url: URL, at time: CMTime) async throws -> CGImage {
                let asset = AVURLAsset(url: url)
                try await loadTracks(of: asset)
                do {
                    return try await frame(of: asset, at: time, tolerance: .zero)
                } catch let ThumbnailError.underlying(error as AVError) where error.code == .noImageAtTime {
                    if let end = try? await asset.loadTracks(withMediaType: .video).first?.load(.timeRange).end, time >= end {
                        // The last frame is the one shown right before the end.
                        let lastTime = end - CMTime(value: 1, timescale: 600)
                        if let lastFrame = try? await frame(of: asset, at: lastTime, tolerance: .zero) {
                            return lastFrame
                        }
                        try Task.checkCancellation()
                    }
                    return try await frame(of: asset, at: time, tolerance: .positiveInfinity)
                }
            }

            /// Loads the tracks of `asset`, which stops when the task is cancelled.
            ///
            /// An image generator would load them too, but goes on doing so when it is cancelled. It reports the
            /// error when loading fails, so this method doesn't.
            private static func loadTracks(of asset: AVURLAsset) async throws {
                // The iteration of a stream ends when the task is cancelled, and that terminates the stream.
                let loading = AsyncStream<Never> { continuation in
                    let task = Task {
                        // Cancelling the task that loads a property doesn't stop loading it, but this asset can.
                        if !Task.isCancelled {
                            _ = try? await asset.load(.tracks)
                        }
                        continuation.finish()
                    }
                    continuation.onTermination = { termination in
                        if case .cancelled = termination {
                            task.cancel()
                            asset.cancelLoading()
                        }
                    }
                }
                for await _ in loading {}
                try Task.checkCancellation()
            }

            /// Returns the frame of `asset` within `tolerance` of `time`; decoding stops when the task is cancelled.
            private static func frame(of asset: AVURLAsset, at time: CMTime, tolerance: CMTime) async throws -> CGImage {
                let frames = AsyncThrowingStream<CGImage, any Error> { continuation in
                    // The generator isn't sendable, but it accepts a cancellation from any thread. Nothing else uses it.
                    nonisolated(unsafe) let generator = AVAssetImageGenerator(asset: asset)
                    generator.appliesPreferredTrackTransform = true
                    generator.requestedTimeToleranceBefore = tolerance
                    generator.requestedTimeToleranceAfter = tolerance
                    generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: time)]) { _, image, _, _, error in
                        if let image {
                            continuation.yield(image)
                            continuation.finish()
                        } else {
                            continuation.finish(throwing: error.map(ThumbnailError.underlying) ?? .failed)
                        }
                    }
                    continuation.onTermination = { _ in
                        generator.cancelAllCGImageGeneration()
                    }
                }
                for try await frame in frames {
                    return frame
                }
                try Task.checkCancellation()
                throw ThumbnailError.failed
            }
        #endif
    }

#endif
