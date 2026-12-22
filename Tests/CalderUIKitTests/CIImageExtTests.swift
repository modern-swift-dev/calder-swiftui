#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if !os(watchOS) && canImport(UIKit)
        import CalderUIKit
        import CoreImage
        import Foundation
        import ImageIO
        import Testing
        import UIKit
        import UniformTypeIdentifiers

        @MainActor struct CIImageExtTests {

            /// Helper to create test image data
            private func createTestImageData() -> Data? {
                let color = UIColor.red
                let image = color.asImage(CGSize(width: 100, height: 100))
                return image.pngData()
            }

            private func createTestUIImage() -> UIImage {
                UIColor.blue.asImage(CGSize(width: 50, height: 50))
            }

            private func createTestCIImage() -> CIImage? {
                guard let data = createTestImageData() else {
                    return nil
                }
                return CIImage(data: data)
            }

            // MARK: - toPNG Tests

            @Test func `to PNG from data valid data`() {
                guard let data = createTestImageData() else {
                    Issue.record("Failed to create test image data")
                    return
                }
                let pngData = CIImage.toPNG(data: data)
                #expect(pngData != nil)
            }

            @Test func `to PNG from data invalid data`() {
                let invalidData = Data("not an image".utf8)
                let pngData = CIImage.toPNG(data: invalidData)
                #expect(pngData == nil)
            }

            @Test func `to PNG from UI image`() {
                let image = createTestUIImage()
                let pngData = CIImage.toPNG(uiImage: image)
                #expect(pngData != nil)
            }

            @Test func `to PNG from UI image with metadata`() {
                let image = createTestUIImage()
                let metadata: NSDictionary = [:]
                let pngData = CIImage.toPNG(image: image, metadata: metadata)
                #expect(pngData != nil)
            }

            @Test func `to PNG from CI image`() {
                guard let ciImage = createTestCIImage() else {
                    Issue.record("Failed to create test CIImage")
                    return
                }
                let pngData = CIImage.toPNG(image: ciImage)
                #expect(pngData != nil)
            }

            // MARK: - toJpeg Tests

            @Test func `to jpeg from data valid data`() {
                guard let data = createTestImageData() else {
                    Issue.record("Failed to create test image data")
                    return
                }
                let jpegData = CIImage.toJpeg(data: data)
                #expect(jpegData != nil)
            }

            @Test func `to jpeg from data custom compression`() {
                guard let data = createTestImageData() else {
                    Issue.record("Failed to create test image data")
                    return
                }
                let jpegData = CIImage.toJpeg(data: data, compression: 0.5)
                #expect(jpegData != nil)
            }

            @Test func `to jpeg from data invalid data`() {
                let invalidData = Data("not an image".utf8)
                let jpegData = CIImage.toJpeg(data: invalidData)
                #expect(jpegData == nil)
            }

            @Test func `to jpeg from UI image`() {
                let image = createTestUIImage()
                let jpegData = CIImage.toJpeg(uiImage: image)
                #expect(jpegData != nil)
            }

            @Test func `to jpeg from UI image custom compression`() {
                let image = createTestUIImage()
                let jpegData = CIImage.toJpeg(uiImage: image, compression: 0.7)
                #expect(jpegData != nil)
            }

            @Test func `to jpeg from UI image with metadata`() {
                let image = createTestUIImage()
                let metadata: NSDictionary = [:]
                let jpegData = CIImage.toJpeg(image: image, metadata: metadata)
                #expect(jpegData != nil)
            }

            @Test func `to jpeg from CI image`() {
                guard let ciImage = createTestCIImage() else {
                    Issue.record("Failed to create test CIImage")
                    return
                }
                let jpegData = CIImage.toJpeg(image: ciImage)
                #expect(jpegData != nil)
            }

            @Test func `to jpeg from CI image custom compression`() {
                guard let ciImage = createTestCIImage() else {
                    Issue.record("Failed to create test CIImage")
                    return
                }
                let jpegData = CIImage.toJpeg(image: ciImage, compression: 0.3)
                #expect(jpegData != nil)
            }

            // MARK: - toHeif Tests

            /// Whether this device can encode HEIF images; simulators and older hardware may not.
            private nonisolated static var heifEncodingIsAvailable: Bool {
                let identifiers = CGImageDestinationCopyTypeIdentifiers() as? [String] ?? []
                return identifiers.contains(UTType.heic.identifier)
            }

            /// Whether `data` decodes as a HEIF image.
            private func isHeif(_ data: Data) -> Bool {
                guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                      let type = CGImageSourceGetType(source).flatMap({ UTType($0 as String) }) else {
                    return false
                }
                // `public.heic` and `public.heif` are sibling types rather than one conforming to the other.
                return type.conforms(to: .heic) || type.conforms(to: .heif)
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `to heif from data valid data`() throws {
                let data = try #require(createTestImageData())
                let heifData = try #require(CIImage.toHeif(data: data))
                #expect(isHeif(heifData))
            }

            @Test func `to heif from data invalid data`() {
                let invalidData = Data("not an image".utf8)
                let heifData = CIImage.toHeif(data: invalidData)
                #expect(heifData == nil)
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `to heif from CI image`() throws {
                let ciImage = try #require(createTestCIImage())
                let heifData = try #require(CIImage.toHeif(image: ciImage))
                #expect(isHeif(heifData))
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `to heif from UI image`() throws {
                let heifData = try #require(CIImage.toHeif(uiImage: createTestUIImage()))
                #expect(isHeif(heifData))
            }

            /// An image stored as 40 × 20 pixels, red on the left and blue on the right, with the given orientation.
            private func createTwoColorImage(orientation: UIImage.Orientation) throws -> UIImage {
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20), format: format).image { context in
                    UIColor.red.setFill()
                    context.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
                    UIColor.blue.setFill()
                    context.fill(CGRect(x: 20, y: 0, width: 20, height: 20))
                }
                return try UIImage(cgImage: #require(image.cgImage), scale: 1, orientation: orientation)
            }

            /// The red, green, and blue values of the pixel at a point measured from the top left of an encoded image.
            private func pixel(x: Int, y: Int, in image: CGImage) throws -> [UInt8] {
                var bytes = [UInt8](repeating: 0, count: 4)
                let colorSpace = try #require(CGColorSpace(name: CGColorSpace.sRGB))
                let context = try #require(CGContext(
                    data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                    space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                ))
                context.draw(image, in: CGRect(x: -x, y: y - image.height + 1, width: image.width, height: image.height))
                return Array(bytes.prefix(3))
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `heif from UI image applies the orientation`() throws {
                // Rotating the stored pixels clockwise for `.right` puts their left side, red, on top.
                let image = try createTwoColorImage(orientation: .right)
                let url = try CIImage.writeHeif(uiImage: image)
                defer { try? FileManager.default.removeItem(at: url) }

                for data in try [#require(CIImage.toHeif(uiImage: image)), Data(contentsOf: url)] {
                    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
                    let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
                    let encoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))

                    #expect((properties?[kCGImagePropertyOrientation] as? Int ?? 1) == 1)
                    #expect(encoded.width == 20)
                    #expect(encoded.height == 40)
                    let top = try pixel(x: 10, y: 5, in: encoded)
                    let bottom = try pixel(x: 10, y: 35, in: encoded)
                    #expect(top[0] > 200 && top[2] < 60, "\(top)")
                    #expect(bottom[2] > 200 && bottom[0] < 60, "\(bottom)")
                }
            }

            @Test func `write heif from data invalid data throws`() {
                let invalidData = Data("not an image".utf8)

                #expect(throws: CIImage.WriteError.encodingFailed) {
                    try CIImage.writeHeif(data: invalidData)
                }
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `write heif from data valid data writes a heif file`() throws {
                let data = try #require(createTestImageData())

                let url = try CIImage.writeHeif(data: data)
                defer { try? FileManager.default.removeItem(at: url) }

                try expectHeifFile(at: url)
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `write heif from UI image writes a heif file`() throws {
                let url = try CIImage.writeHeif(uiImage: createTestUIImage())
                defer { try? FileManager.default.removeItem(at: url) }

                try expectHeifFile(at: url)
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `write heif from UI image with metadata writes a heif file`() throws {
                let url = try CIImage.writeHeif(image: createTestUIImage(), metadata: [:])
                defer { try? FileManager.default.removeItem(at: url) }

                try expectHeifFile(at: url)
            }

            @Test(.enabled(if: heifEncodingIsAvailable))
            func `write heif from CI image writes a heif file`() throws {
                let ciImage = try #require(createTestCIImage())

                let url = try CIImage.writeHeif(image: ciImage)
                defer { try? FileManager.default.removeItem(at: url) }

                try expectHeifFile(at: url)
            }

            private func expectHeifFile(at url: URL, sourceLocation: SourceLocation = #_sourceLocation) throws {
                #expect(url.pathExtension == "heif", sourceLocation: sourceLocation)
                #expect(try isHeif(Data(contentsOf: url)), sourceLocation: sourceLocation)
            }

            @Test func `PNGs have 8 bits per channel`() throws {
                let image = try #require(createTestCIImage())
                let url = try CIImage.writePNG(image: image)
                defer { try? FileManager.default.removeItem(at: url) }

                for data in try [#require(CIImage.toPNG(image: image)), Data(contentsOf: url)] {
                    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
                    let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
                    #expect(properties?[kCGImagePropertyDepth] as? Int == 8)
                }
            }

            // MARK: - writePNG Tests

            @Test func `write PNG from UI image`() throws {
                let image = createTestUIImage()
                let url = try CIImage.writePNG(uiImage: image)
                #expect(url.pathExtension == "png")
                try FileManager.default.removeItem(at: url)
            }

            @Test func `write PNG from UI image throws when encoding fails`() {
                #expect(throws: CIImage.WriteError.encodingFailed) {
                    try CIImage.writePNG(uiImage: UIImage())
                }
            }

            @Test func `write PNG from data`() throws {
                guard let data = createTestImageData() else {
                    Issue.record("Failed to create test image data")
                    return
                }
                let url = try CIImage.writePNG(data: data)
                #expect(url.pathExtension == "png")
                try FileManager.default.removeItem(at: url)
            }

            @Test func `write PNG from data invalid data throws`() {
                let invalidData = Data("not an image".utf8)

                #expect(throws: CIImage.WriteError.encodingFailed) {
                    try CIImage.writePNG(data: invalidData)
                }
            }

            @Test func `write PNG from UI image with metadata throws when the image has no data`() {
                #expect(throws: CIImage.WriteError.encodingFailed) {
                    try CIImage.writePNG(image: UIImage(), metadata: [:])
                }
            }

            @Test func `write PNG from UI image with metadata`() throws {
                let url = try CIImage.writePNG(image: createTestUIImage(), metadata: [:])
                defer { try? FileManager.default.removeItem(at: url) }

                #expect(url.pathExtension == "png")
            }

            @Test func `write PNG from CI image`() throws {
                guard let ciImage = createTestCIImage() else {
                    Issue.record("Failed to create test CIImage")
                    return
                }
                let url = try CIImage.writePNG(image: ciImage)
                #expect(url.pathExtension == "png")
                try FileManager.default.removeItem(at: url)
            }

            // MARK: - writeJpeg Tests

            @Test func `write jpeg from UI image`() throws {
                let image = createTestUIImage()
                let url = try CIImage.writeJpeg(uiImage: image)
                #expect(url.pathExtension == "jpg")
                try FileManager.default.removeItem(at: url)
            }

            @Test func `write jpeg from UI image custom compression`() throws {
                let image = createTestUIImage()
                let url = try CIImage.writeJpeg(uiImage: image, compression: 0.5)
                #expect(url.pathExtension == "jpg")
                try FileManager.default.removeItem(at: url)
            }

            @Test func `write jpeg from UI image throws when encoding fails`() {
                #expect(throws: CIImage.WriteError.encodingFailed) {
                    try CIImage.writeJpeg(uiImage: UIImage())
                }
            }

            @Test func `write jpeg from data`() throws {
                guard let data = createTestImageData() else {
                    Issue.record("Failed to create test image data")
                    return
                }
                let url = try CIImage.writeJpeg(data: data)
                #expect(url.pathExtension == "jpg")
                try FileManager.default.removeItem(at: url)
            }

            @Test func `write jpeg from CI image`() throws {
                guard let ciImage = createTestCIImage() else {
                    Issue.record("Failed to create test CIImage")
                    return
                }
                let url = try CIImage.writeJpeg(image: ciImage)
                #expect(url.pathExtension == "jpg")
                try FileManager.default.removeItem(at: url)
            }

            @Test func `write jpeg from data invalid data throws`() {
                let invalidData = Data("not an image".utf8)

                #expect(throws: CIImage.WriteError.encodingFailed) {
                    try CIImage.writeJpeg(data: invalidData)
                }
            }

            @Test func `write jpeg from UI image with metadata throws when the image has no data`() {
                #expect(throws: CIImage.WriteError.encodingFailed) {
                    try CIImage.writeJpeg(image: UIImage(), metadata: [:])
                }
            }

            @Test func `write jpeg from UI image with metadata`() throws {
                let url = try CIImage.writeJpeg(image: createTestUIImage(), metadata: [:])
                defer { try? FileManager.default.removeItem(at: url) }

                #expect(url.pathExtension == "jpg")
            }
        }
    #endif

#endif
