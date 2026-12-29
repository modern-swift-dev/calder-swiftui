#if canImport(CoreImage) && !os(watchOS)
    import CalderUIKit
    import CoreGraphics
    import CoreImage
    import Foundation
    import ImageIO
    import Testing
    import UniformTypeIdentifiers
    #if canImport(UIKit)
        import UIKit
    #endif

    struct CIImageColorTests {

        /// Every conversion of encoded data or a `CIImage`.
        enum Conversion: CaseIterable {
            case toHeifFromData
            case toHeifFromImage
            case writeHeifFromData
            case writeHeifFromImage
            case toPNGFromData
            case toPNGFromImage
            case writePNGFromData
            case writePNGFromImage
            case toJpegFromData
            case toJpegFromImage
            case writeJpegFromData
            case writeJpegFromImage

            static let jpeg: [Self] = [.toJpegFromData, .toJpegFromImage, .writeJpegFromData, .writeJpegFromImage]

            private static let heif: [Self] = [.toHeifFromData, .toHeifFromImage, .writeHeifFromData, .writeHeifFromImage]

            /// The conversions this device can encode; simulators and older hardware may not encode HEIF.
            static var available: [Self] {
                let identifiers = CGImageDestinationCopyTypeIdentifiers() as? [String] ?? []
                return identifiers.contains(UTType.heic.identifier) ? allCases : allCases.filter { !heif.contains($0) }
            }

            /// Converts `image`, encoded as PNG first by the conversions that take data.
            func data(of image: CGImage) throws -> Data {
                let ciImage = CIImage(cgImage: image)
                return switch self {
                    case .toHeifFromData: try #require(CIImage.toHeif(data: encoded(image)))
                    case .toHeifFromImage: try #require(CIImage.toHeif(image: ciImage))
                    case .writeHeifFromData: try contents(of: CIImage.writeHeif(data: encoded(image)))
                    case .writeHeifFromImage: try contents(of: CIImage.writeHeif(image: ciImage))
                    case .toPNGFromData: try #require(CIImage.toPNG(data: encoded(image)))
                    case .toPNGFromImage: try #require(CIImage.toPNG(image: ciImage))
                    case .writePNGFromData: try contents(of: CIImage.writePNG(data: encoded(image)))
                    case .writePNGFromImage: try contents(of: CIImage.writePNG(image: ciImage))
                    case .toJpegFromData: try #require(CIImage.toJpeg(data: encoded(image), compression: 1))
                    case .toJpegFromImage: try #require(CIImage.toJpeg(image: ciImage, compression: 1))
                    case .writeJpegFromData: try contents(of: CIImage.writeJpeg(data: encoded(image), compression: 1))
                    case .writeJpegFromImage: try contents(of: CIImage.writeJpeg(image: ciImage, compression: 1))
                }
            }

            private func encoded(_ image: CGImage) throws -> Data {
                // PNG has no CMYK, TIFF has every colour space.
                let type: UTType = image.colorSpace?.model == .cmyk ? .tiff : .png
                let data = NSMutableData()
                let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
                CGImageDestinationAddImage(destination, image, nil)
                try #require(CGImageDestinationFinalize(destination))
                return data as Data
            }

            private func contents(of url: URL) throws -> Data {
                defer { try? FileManager.default.removeItem(at: url) }
                return try Data(contentsOf: url)
            }
        }

        // MARK: - Helpers

        /// A 16 × 16 pixel image filled with one colour, in the colour space of that colour.
        private func filledImage(_ space: CGColorSpace, _ components: [CGFloat], _ alpha: CGImageAlphaInfo) throws -> CGImage {
            let context = try #require(CGContext(
                data: nil, width: 16, height: 16, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: alpha.rawValue
            ))
            try context.setFillColor(#require(CGColor(colorSpace: space, components: components)))
            context.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
            return try #require(context.makeImage())
        }

        private func displayP3() throws -> CGColorSpace {
            try #require(CGColorSpace(name: CGColorSpace.displayP3))
        }

        private func sRGB() throws -> CGColorSpace {
            try #require(CGColorSpace(name: CGColorSpace.sRGB))
        }

        /// The red, green, and blue values, in `space`, of the middle of an encoded image.
        private func middle(of data: Data, in space: CGColorSpace) throws -> [Int] {
            let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
            let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
            let context = try #require(CGContext(
                data: nil, width: 16, height: 16, bitsPerComponent: 8, bytesPerRow: 64,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            context.draw(image, in: CGRect(x: 0, y: 0, width: 16, height: 16))
            let bytes = try #require(context.data).assumingMemoryBound(to: UInt8.self)
            let offset = 8 * 64 + 8 * 4
            return (0 ..< 3).map { Int(bytes[offset + $0]) }
        }

        /// Lossy encoders change a component slightly; the sRGB version of Display P3 red is 21 or more away.
        private func isClose(_ color: [Int], to expected: [Int]) -> Bool {
            zip(color, expected).allSatisfy { abs($0 - $1) <= 6 }
        }

        // MARK: - Wide colour

        @Test(arguments: Conversion.available)
        func `conversions keep Display P3 colours`(conversion: Conversion) throws {
            let image = try filledImage(displayP3(), [1, 0, 0, 1], .premultipliedLast)

            let red = try middle(of: conversion.data(of: image), in: displayP3())

            #expect(isClose(red, to: [255, 0, 0]), "\(red)")
        }

        @Test(arguments: Conversion.available)
        func `conversions of images without an RGB colour profile use sRGB`(conversion: Conversion) throws {
            let gray = try filledImage(CGColorSpaceCreateDeviceGray(), [1, 1], .none)
            let cmyk = try filledImage(CGColorSpaceCreateDeviceCMYK(), [0, 0, 0, 0, 1], .none)
            let deviceRGB = try filledImage(CGColorSpaceCreateDeviceRGB(), [1, 1, 1, 1], .premultipliedLast)

            for image in [gray, cmyk, deviceRGB] {
                let data = try conversion.data(of: image)
                let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
                let space = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil)?.colorSpace)
                let white = try middle(of: data, in: sRGB())

                #expect(space.model == .rgb)
                #expect(!space.isWideGamutRGB)
                #expect(isClose(white, to: [255, 255, 255]), "\(white)")
            }
        }

        // MARK: - Transparency

        @Test(arguments: Conversion.jpeg)
        func `JPEG conversions put transparent areas on white`(conversion: Conversion) throws {
            let clear = try filledImage(sRGB(), [0, 0, 0, 0], .premultipliedLast)
            let shadow = try filledImage(sRGB(), [0, 0, 0, 0.5], .premultipliedLast)

            let white = try middle(of: conversion.data(of: clear), in: sRGB())
            let gray = try middle(of: conversion.data(of: shadow), in: sRGB())

            #expect(isClose(white, to: [255, 255, 255]), "\(white)")
            #expect(isClose(gray, to: [127, 127, 127]), "\(gray)")
        }

        @Test func `JPEG conversions keep the metadata of the image`() throws {
            let image = try CIImage(cgImage: filledImage(sRGB(), [1, 0, 0, 1], .premultipliedLast))
                .settingProperties([kCGImagePropertyTIFFDictionary as String: [kCGImagePropertyTIFFArtist as String: "Calder"]])

            let data = try #require(CIImage.toJpeg(image: image))

            let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
            let tiff = properties?[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
            #expect(tiff?[kCGImagePropertyTIFFArtist] as? String == "Calder")
        }

        #if canImport(UIKit)
            // MARK: - UIImage

            @Test(arguments: ImageExport.available)
            func `exports of a UIImage keep Display P3 colours`(export: ImageExport) throws {
                let image = try UIImage(cgImage: filledImage(displayP3(), [1, 0, 0, 1], .premultipliedLast), scale: 1, orientation: .right)

                let red = try middle(of: export.data(of: image), in: displayP3())

                #expect(isClose(red, to: [255, 0, 0]), "\(red)")
            }

            @Test func `with no alpha channel keeps Display P3 colours and resizing reduces them to sRGB`() async throws {
                let image = try UIImage(cgImage: filledImage(displayP3(), [1, 0, 0, 1], .premultipliedLast))

                let opaque = try #require(image.withNoAlphaChannel().pngData())
                let resized = try #require(await image.resize(CGSize(width: 16, height: 16)).pngData())
                let fitted = try #require(await image.resizeToFit(16).pngData())

                #expect(try isClose(middle(of: opaque, in: displayP3()), to: [255, 0, 0]))
                #expect(try isClose(middle(of: resized, in: displayP3()), to: [234, 51, 35]))
                #expect(try isClose(middle(of: fitted, in: displayP3()), to: [234, 51, 35]))
            }

            @Test(arguments: ImageExport.jpeg)
            func `JPEG exports of a UIImage put transparent areas on white`(export: ImageExport) throws {
                let clear = try filledImage(sRGB(), [0, 0, 0, 0], .premultipliedLast)
                let shadow = try filledImage(sRGB(), [0, 0, 0, 0.5], .premultipliedLast)

                for (wrap, name) in [({ UIImage(cgImage: $0) }, "CGImage"), ({ UIImage(ciImage: CIImage(cgImage: $0)) }, "CIImage")] as [((CGImage) -> UIImage, String)] {
                    let white = try middle(of: export.data(of: wrap(clear)), in: sRGB())
                    let gray = try middle(of: export.data(of: wrap(shadow)), in: sRGB())

                    #expect(isClose(white, to: [255, 255, 255]), "\(name) \(white)")
                    #expect(isClose(gray, to: [127, 127, 127]), "\(name) \(gray)")
                }
            }
        #endif
    }
#endif
