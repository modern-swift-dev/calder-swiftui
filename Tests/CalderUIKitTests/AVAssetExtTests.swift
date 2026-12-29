#if canImport(AVFoundation) && (os(iOS) || os(macOS) || targetEnvironment(macCatalyst) || os(tvOS) || os(visionOS))
    import AVFoundation
    import CalderUIKit
    import Foundation
    import Network
    import Testing

    #if canImport(AppKit) && !targetEnvironment(macCatalyst)
        import AppKit
    #else
        import UIKit
    #endif

    struct AVAssetExtTests {

        @Test func `thumbnail with missing file throws`() async {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("missing-video-\(UUID()).mov")

            do {
                _ = try await AVAsset.thumbnail(url: url)
                Issue.record("Expected thumbnail generation to throw")
            } catch {
                #expect(error is AVAsset.ThumbnailError)
            }
        }

        @Test func `thumbnail data with missing file throws`() async {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("missing-video-\(UUID()).mov")

            do {
                _ = try await AVAsset.thumbnailData(url: url)
                Issue.record("Expected thumbnail data generation to throw")
            } catch {
                #expect(error is AVAsset.ThumbnailError)
            }
        }

        @Test(.timeLimit(.minutes(1))) func `thumbnail of a real video returns an image`() async throws {
            let url = try await Self.makeVideo()
            defer { try? FileManager.default.removeItem(at: url) }

            let image = try await AVAsset.thumbnail(url: url)

            #expect(image.size.width > 0)
            #expect(image.size.height > 0)
        }

        @Test(.timeLimit(.minutes(1))) func `thumbnail data of a real video returns data`() async throws {
            let url = try await Self.makeVideo()
            defer { try? FileManager.default.removeItem(at: url) }

            let data = try await AVAsset.thumbnailData(url: url)

            #expect(data?.isEmpty == false)
        }

        /// The colours of the test movie, one per second.
        enum MovieColor: Int, CaseIterable {
            case red
            case green
            case blue

            /// The BGRA bytes of this colour.
            var bytes: [UInt8] {
                switch self {
                    case .red: [0, 0, 255, 255]
                    case .green: [0, 255, 0, 255]
                    case .blue: [255, 0, 0, 255]
                }
            }

            /// The colour with the highest component in the middle of `image`.
            init?(_ image: CGImage) {
                guard let bitmap = RGBABitmap(image: image) else {
                    return nil
                }
                let pixel = bitmap.pixel(x: bitmap.width / 2, y: bitmap.height / 2)
                let components = [pixel.red, pixel.green, pixel.blue]
                guard let highest = components.max(), let index = components.firstIndex(of: highest) else {
                    return nil
                }
                self.init(rawValue: index)
            }
        }

        private func color(at seconds: Double, of url: URL) async throws -> MovieColor? {
            let image = try await AVAsset.thumbnail(url: url, at: CMTime(seconds: seconds, preferredTimescale: 600))
            #if canImport(AppKit) && !targetEnvironment(macCatalyst)
                return image.cgImage(forProposedRect: nil, context: nil, hints: nil).flatMap(MovieColor.init)
            #else
                return image.cgImage.flatMap(MovieColor.init)
            #endif
        }

        @Test(.timeLimit(.minutes(1))) func `thumbnail shows the frame at the requested time`() async throws {
            let url = try await Self.makeVideo(frames: 30)
            defer { try? FileManager.default.removeItem(at: url) }

            #expect(try await color(at: 0, of: url) == .red)
            #expect(try await color(at: 0.95, of: url) == .red)
            #expect(try await color(at: 1, of: url) == .green)
            #expect(try await color(at: 1.95, of: url) == .green)
            #expect(try await color(at: 2.5, of: url) == .blue)
        }

        @Test(.timeLimit(.minutes(1))) func `thumbnail past the end of the video shows its last frame`() async throws {
            let url = try await Self.makeVideo(frames: 30)
            defer { try? FileManager.default.removeItem(at: url) }

            #expect(try await color(at: 60, of: url) == .blue)
        }

        @Test(.timeLimit(.minutes(1))) func `thumbnail of a cancelled task throws a cancellation error`() async throws {
            let url = try await Self.makeVideo()
            defer { try? FileManager.default.removeItem(at: url) }

            let task = Task {
                withUnsafeCurrentTask { $0?.cancel() }
                _ = try await AVAsset.thumbnail(url: url)
            }

            await #expect(throws: CancellationError.self) { try await task.value }
        }

        @Test(.timeLimit(.minutes(1))) func `cancelling the task stops loading a remote video`() async throws {
            // A server that receives requests and never answers, so that the video is still loading.
            enum Event { case ready, requested, closed }
            let (events, continuation) = AsyncStream.makeStream(of: Event.self)
            let listener = try NWListener(using: .tcp, on: .any)
            defer { listener.cancel() }
            listener.stateUpdateHandler = { state in
                if case .ready = state {
                    continuation.yield(.ready)
                }
            }
            listener.newConnectionHandler = { connection in
                connection.start(queue: .global())
                connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { _, _, _, _ in
                    continuation.yield(.requested)
                    connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { _, _, _, _ in
                        continuation.yield(.closed)
                    }
                }
            }
            listener.start(queue: .global())
            var iterator = events.makeAsyncIterator()
            #expect(await iterator.next() == .ready)
            let port = try #require(listener.port)
            let url = try #require(URL(string: "http://127.0.0.1:\(port.rawValue)/video.mov"))

            let task = Task { _ = try await AVAsset.thumbnail(url: url) }
            #expect(await iterator.next() == .requested)
            task.cancel()

            await #expect(throws: CancellationError.self) { try await task.value }
            #expect(await iterator.next() == .closed)
        }

        /// Creates a movie of 10 frames per second with one keyframe, the first, that changes its colour every second.
        private static func makeVideo(frames: Int = 3) async throws -> URL {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("calder-video-\(UUID()).mov")
            let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
            let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: 64,
                AVVideoHeightKey: 64,
                AVVideoCompressionPropertiesKey: [AVVideoMaxKeyFrameIntervalKey: 1000]
            ])
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: input,
                sourcePixelBufferAttributes: [
                    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                    kCVPixelBufferWidthKey as String: 64,
                    kCVPixelBufferHeightKey as String: 64
                ]
            )
            writer.add(input)
            writer.startWriting()
            writer.startSession(atSourceTime: .zero)

            for frame in 0 ..< frames {
                var buffer: CVPixelBuffer?
                CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_32BGRA, nil, &buffer)
                while !input.isReadyForMoreMediaData {
                    try await Task.sleep(for: .milliseconds(10))
                }
                if let buffer {
                    try fill(buffer, with: #require(MovieColor(rawValue: frame / 10)))
                    adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 10))
                }
            }
            input.markAsFinished()
            await writer.finishWriting()
            return url
        }

        private static func fill(_ buffer: CVPixelBuffer, with color: MovieColor) throws {
            CVPixelBufferLockBaseAddress(buffer, [])
            defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
            let pixels = try #require(CVPixelBufferGetBaseAddress(buffer)).assumingMemoryBound(to: UInt8.self)
            for y in 0 ..< CVPixelBufferGetHeight(buffer) {
                for x in 0 ..< CVPixelBufferGetWidth(buffer) {
                    for (component, byte) in color.bytes.enumerated() {
                        pixels[y * CVPixelBufferGetBytesPerRow(buffer) + x * 4 + component] = byte
                    }
                }
            }
        }
    }
#endif
