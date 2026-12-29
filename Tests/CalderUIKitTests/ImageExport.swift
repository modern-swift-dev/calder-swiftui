#if canImport(UIKit) && !os(watchOS)
    import CalderUIKit
    import CoreImage
    import Foundation
    import ImageIO
    import Testing
    import UIKit
    import UniformTypeIdentifiers

    /// Every `CIImage` helper that exports a `UIImage`.
    enum ImageExport: CaseIterable {
        case toHeif
        case writeHeif
        case writeHeifWithMetadata
        case toPNG
        case toPNGWithMetadata
        case writePNG
        case writePNGWithMetadata
        case toJpeg
        case toJpegWithMetadata
        case writeJpeg
        case writeJpegWithMetadata

        /// The exports this device can encode; simulators and older hardware may not encode HEIF.
        static var available: [Self] {
            let identifiers = CGImageDestinationCopyTypeIdentifiers() as? [String] ?? []
            return identifiers.contains(UTType.heic.identifier) ? allCases : allCases.filter { !$0.isHeif }
        }

        static var availableWithMetadata: [Self] {
            available.filter(\.acceptsMetadata)
        }

        static var jpeg: [Self] {
            [.toJpeg, .toJpegWithMetadata, .writeJpeg, .writeJpegWithMetadata]
        }

        private var isHeif: Bool {
            switch self {
                case .toHeif,
                     .writeHeif,
                     .writeHeifWithMetadata: true
                default: false
            }
        }

        private var acceptsMetadata: Bool {
            switch self {
                case .writeHeifWithMetadata,
                     .toPNGWithMetadata,
                     .writePNGWithMetadata,
                     .toJpegWithMetadata,
                     .writeJpegWithMetadata: true
                default: false
            }
        }

        /// Exports `image` and returns the encoded data. `metadata` is ignored by the helpers that don't accept it.
        func data(of image: UIImage, metadata: NSDictionary = [:]) throws -> Data {
            switch self {
                case .toHeif: try #require(CIImage.toHeif(uiImage: image))
                case .writeHeif: try Self.contents(of: CIImage.writeHeif(uiImage: image))
                case .writeHeifWithMetadata: try Self.contents(of: CIImage.writeHeif(image: image, metadata: metadata))
                case .toPNG: try #require(CIImage.toPNG(uiImage: image))
                case .toPNGWithMetadata: try #require(CIImage.toPNG(image: image, metadata: metadata))
                case .writePNG: try Self.contents(of: CIImage.writePNG(uiImage: image))
                case .writePNGWithMetadata: try Self.contents(of: CIImage.writePNG(image: image, metadata: metadata))
                case .toJpeg: try #require(CIImage.toJpeg(uiImage: image, compression: 1))
                case .toJpegWithMetadata: try #require(CIImage.toJpeg(image: image, metadata: metadata, compression: 1))
                case .writeJpeg: try Self.contents(of: CIImage.writeJpeg(uiImage: image, compression: 1))
                case .writeJpegWithMetadata: try Self.contents(of: CIImage.writeJpeg(image: image, metadata: metadata, compression: 1))
            }
        }

        private static func contents(of url: URL) throws -> Data {
            defer { try? FileManager.default.removeItem(at: url) }
            return try Data(contentsOf: url)
        }
    }
#endif
