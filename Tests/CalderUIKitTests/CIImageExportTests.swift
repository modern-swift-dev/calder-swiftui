#if canImport(UIKit) && !os(watchOS)
    import CalderUIKit
    import CoreImage
    import Foundation
    import ImageIO
    import Testing
    import UIKit

    @MainActor struct CIImageExportTests {

        /// Checks that encoded `data` shows red in the given corner and blue elsewhere, in a viewer that applies orientation tags.
        private func expectUpright(_ data: Data, _ placement: CornerImage.Placement, sourceLocation: SourceLocation = #_sourceLocation) throws {
            let source = try #require(CGImageSourceCreateWithData(data as CFData, nil), sourceLocation: sourceLocation)
            let displayed = try #require(CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: 40
            ] as CFDictionary), sourceLocation: sourceLocation)
            let bitmap = try #require(RGBABitmap(image: displayed), sourceLocation: sourceLocation)

            #expect(bitmap.width == placement.width, sourceLocation: sourceLocation)
            #expect(bitmap.height == placement.height, sourceLocation: sourceLocation)
            for corner in CornerImage.Corner.allCases {
                let pixel = corner.pixel(in: bitmap)
                let isRed = pixel.red > 170 && pixel.blue < 90
                let isBlue = pixel.blue > 170 && pixel.red < 90
                #expect(corner == placement.corner ? isRed : isBlue, "\(corner): \(pixel)", sourceLocation: sourceLocation)
            }
        }

        private func properties(of data: Data) throws -> [CFString: Any] {
            let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
            return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        }

        @Test(arguments: ImageExport.available, CornerImage.placements)
        func `exports without an orientation in the metadata are upright`(export: ImageExport, placement: CornerImage.Placement) throws {
            let image = try CornerImage.make(corner: .red, rest: .blue, orientation: placement.orientation)
            let metadata: NSDictionary = [kCGImagePropertyExifDictionary: [kCGImagePropertyExifLensModel: "Calder"]]

            try expectUpright(export.data(of: image, metadata: metadata), placement)
        }

        @Test(arguments: ImageExport.availableWithMetadata, [1, 3, 6, 8])
        func `exports ignore the orientation in the metadata`(export: ImageExport, orientation: Int) throws {
            let metadata: NSDictionary = [
                kCGImagePropertyOrientation: orientation,
                kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFOrientation: orientation]
            ]

            for placement in CornerImage.placements where [.up, .right, .leftMirrored].contains(placement.orientation) {
                let image = try CornerImage.make(corner: .red, rest: .blue, orientation: placement.orientation)
                try expectUpright(export.data(of: image, metadata: metadata), placement)
            }
        }

        @Test(arguments: ImageExport.availableWithMetadata)
        func `exports keep the other metadata`(export: ImageExport) throws {
            let image = try CornerImage.make(corner: .red, rest: .blue, orientation: .right)
            let metadata: NSDictionary = [
                kCGImagePropertyOrientation: 6,
                kCGImagePropertyExifDictionary: [kCGImagePropertyExifLensModel: "Calder lens"],
                kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFOrientation: 6, kCGImagePropertyTIFFModel: "Calder camera"],
                kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 45.5, kCGImagePropertyGPSLatitudeRef: "N"]
            ]

            let properties = try properties(of: export.data(of: image, metadata: metadata))

            let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any]
            let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
            let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any]
            #expect(exif?[kCGImagePropertyExifLensModel] as? String == "Calder lens")
            #expect(tiff?[kCGImagePropertyTIFFModel] as? String == "Calder camera")
            #expect(gps?[kCGImagePropertyGPSLatitude] as? Double == 45.5)
            #expect(properties[kCGImagePropertyOrientation] as? Int ?? 1 == 1)
        }

        @Test(arguments: ImageExport.available, CornerImage.placements)
        func `images backed by a Core Image image are exported upright`(export: ImageExport, placement: CornerImage.Placement) throws {
            let stored = try #require(CornerImage.make(corner: .red, rest: .blue).cgImage)
            let filtered = CIImage(cgImage: stored).applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1])
            let image = UIImage(ciImage: filtered, scale: 1, orientation: placement.orientation)

            try expectUpright(export.data(of: image), placement)
        }

        @Test(arguments: ImageExport.available)
        func `images backed by a Core Image image with an orientation property are exported as displayed`(export: ImageExport) throws {
            let stored = try #require(CornerImage.make(corner: .red, rest: .blue).cgImage)
            // UIKit ignores the property, so the image is displayed as it is stored.
            let tagged = CIImage(cgImage: stored).settingProperties([kCGImagePropertyOrientation as String: 6])

            try expectUpright(export.data(of: UIImage(ciImage: tagged)), CornerImage.placements[0])
        }
    }
#endif
