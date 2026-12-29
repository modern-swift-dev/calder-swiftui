#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if canImport(UIKit) && !os(watchOS)
        import CalderUIKit
        import CoreGraphics
        import Foundation
        import Testing
        import UIKit

        @MainActor struct UIImageColorMaskTests {

            /// Helper to create a simple test image
            private func createTestImage(size: CGSize = CGSize(width: 100, height: 100), color: UIColor = .red) -> UIImage {
                color.asImage(size)
            }

            // MARK: - ColorRange Tests

            @Test func `color range valid range`() {
                let range = ColorRange(0, 255)
                #expect(range.lower == 0)
                #expect(range.upper == 255)
            }

            @Test func `color range clamped values`() {
                let range = ColorRange(50, 200)
                #expect(range.lower == 50)
                #expect(range.upper == 200)
            }

            @Test func `color range clamped to max`() {
                let range = ColorRange(0, 300)
                #expect(range.upper == 255)
            }

            @Test func `color range clamped to min`() {
                let range = ColorRange(-10, 100)
                #expect(range.lower == 0)
            }

            @Test func `color range equality`() {
                #expect(ColorRange(10, 20) == ColorRange(10, 20))
                #expect(ColorRange(10, 20) != ColorRange(10, 21))
                #expect(ColorRange(10, 20) != ColorRange(9, 20))
            }

            // MARK: - ColorRanges Tests

            @Test func `color ranges equality`() {
                let base = ColorRanges(red: ColorRange(0, 50), green: ColorRange(100, 150), blue: ColorRange(200, 255))
                let same = ColorRanges(red: ColorRange(0, 50), green: ColorRange(100, 150), blue: ColorRange(200, 255))
                let other = ColorRanges(red: ColorRange(0, 50), green: ColorRange(100, 150), blue: ColorRange(200, 254))
                #expect(base == same)
                #expect(base != other)
            }

            @Test func `color ranges cross concurrency domains`() async {
                let ranges = ColorRanges(UIColor.red)
                let copy = await Task.detached { ranges }.value
                #expect(copy == ranges)
            }

            @Test func `color ranges init with ranges`() {
                let red = ColorRange(0, 50)
                let green = ColorRange(100, 150)
                let blue = ColorRange(200, 255)
                let ranges = ColorRanges(red: red, green: green, blue: blue)

                #expect(ranges.red.lower == 0)
                #expect(ranges.red.upper == 50)
                #expect(ranges.green.lower == 100)
                #expect(ranges.green.upper == 150)
                #expect(ranges.blue.lower == 200)
                #expect(ranges.blue.upper == 255)
            }

            private func bounds(_ range: ColorRange) -> [CGFloat] {
                [range.lower, range.upper]
            }

            @Test func `color ranges init with color uses 0 to 255 components`() {
                let ranges = ColorRanges(UIColor.red)

                #expect(bounds(ranges.red) == [255, 255])
                #expect(bounds(ranges.green) == [0, 0])
                #expect(bounds(ranges.blue) == [0, 0])
            }

            @Test func `color ranges init with color and fuzz`() {
                let ranges = ColorRanges(UIColor.green, 10)

                #expect(bounds(ranges.red) == [0, 10])
                #expect(bounds(ranges.green) == [245, 255])
                #expect(bounds(ranges.blue) == [0, 10])
            }

            @Test func `color ranges init with two colors`() {
                let ranges = ColorRanges(UIColor.black, UIColor.white)

                #expect(bounds(ranges.red) == [0, 255])
                #expect(bounds(ranges.green) == [0, 255])
                #expect(bounds(ranges.blue) == [0, 255])
            }

            @Test func `color ranges init with two colors and fuzz`() {
                let ranges = ColorRanges(UIColor.blue, UIColor.cyan, 5)

                #expect(bounds(ranges.red) == [0, 5])
                #expect(bounds(ranges.green) == [0, 255])
                #expect(bounds(ranges.blue) == [250, 255])
            }

            @Test func `color ranges init with unordered colors is normalised`() {
                let ranges = ColorRanges(UIColor(red: 0.75, green: 0.25, blue: 1, alpha: 1), UIColor(red: 0.25, green: 0.75, blue: 0, alpha: 1))

                #expect(bounds(ranges.red) == [63.75, 191.25])
                #expect(bounds(ranges.green) == [63.75, 191.25])
                #expect(bounds(ranges.blue) == [0, 255])
            }

            // MARK: - UIGraphicsImageRendererFormat Tests

            @Test func `renderer format transparent`() {
                let format = UIGraphicsImageRendererFormat.transparent()
                #expect(format.opaque == false)
            }

            @Test func `renderer format opaque`() {
                let format = UIGraphicsImageRendererFormat.opaque()
                #expect(format.opaque == true)
            }

            // MARK: - UIImage withNoAlphaChannel Tests

            @Test func `with no alpha channel returns image`() {
                let image = createTestImage()
                let opaqueImage = image.withNoAlphaChannel()
                #expect(opaqueImage.size.width == 100)
                #expect(opaqueImage.size.height == 100)
            }

            // MARK: - UIImage withColorMasked Tests

            /// A 1x image whose left half is `left` and right half is `right`.
            private func createSplitImage(left: UIColor, right: UIColor, size: CGSize = CGSize(width: 20, height: 10)) -> UIImage {
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                format.preferredRange = .standard
                return UIGraphicsImageRenderer(size: size, format: format).image { context in
                    left.setFill()
                    context.fill(CGRect(x: 0, y: 0, width: size.width / 2, height: size.height))
                    right.setFill()
                    context.fill(CGRect(x: size.width / 2, y: 0, width: size.width / 2, height: size.height))
                }
            }

            /// The pixels at the centre of the left and right halves of `image`.
            private func halfPixels(of image: UIImage) throws -> (left: RGBABitmap.Pixel, right: RGBABitmap.Pixel) {
                let bitmap = try #require(image.cgImage.flatMap { RGBABitmap(image: $0) })
                let y = bitmap.height / 2
                return (bitmap.pixel(x: bitmap.width / 4, y: y), bitmap.pixel(x: bitmap.width * 3 / 4, y: y))
            }

            @Test func `with color masked replaces pixels matching a colour`() throws {
                let image = createSplitImage(left: .white, right: .blue)

                let masked = try #require(image.withColorMasked(.red, ColorRanges(UIColor.white)))

                let pixels = try halfPixels(of: masked)
                #expect(pixels.left == .red)
                #expect(pixels.right == .blue)
            }

            @Test func `with color masked replaces pixels within explicit ranges`() throws {
                let image = createSplitImage(left: .white, right: .blue)
                let range = ColorRanges(red: ColorRange(0, 50), green: ColorRange(0, 50), blue: ColorRange(200, 255))

                let masked = try #require(image.withColorMasked(.green, range))

                let pixels = try halfPixels(of: masked)
                #expect(pixels.left == .white)
                #expect(pixels.right == .green)
            }

            @Test func `with color masked accepts unordered colour bounds`() throws {
                let image = createSplitImage(left: .white, right: .black)

                let masked = try #require(image.withColorMasked(.red, ColorRanges(UIColor.white, UIColor(white: 0.5, alpha: 1))))

                let pixels = try halfPixels(of: masked)
                #expect(pixels.left == .red)
                #expect(pixels.right == .black)
            }

            // MARK: - Pixels, orientation and scale

            @Test(arguments: CornerImage.placements)
            func `with color masked keeps the orientation`(placement: CornerImage.Placement) throws {
                let image = try CornerImage.make(corner: .red, rest: .blue, orientation: placement.orientation)

                let bitmap = try RGBABitmap(rendering: #require(image.withColorMasked(.green, ColorRanges(.red))))

                #expect(bitmap.width == placement.width)
                #expect(bitmap.height == placement.height)
                for corner in CornerImage.Corner.allCases {
                    #expect(corner.pixel(in: bitmap) == (corner == placement.corner ? .green : .blue), "\(corner)")
                }
            }

            @Test(arguments: CornerImage.placements)
            func `with no alpha channel keeps the orientation`(placement: CornerImage.Placement) throws {
                let image = try CornerImage.make(corner: .red, rest: .blue, orientation: placement.orientation)

                let bitmap = try RGBABitmap(rendering: image.withNoAlphaChannel())

                #expect(bitmap.width == placement.width)
                #expect(bitmap.height == placement.height)
                for corner in CornerImage.Corner.allCases {
                    #expect(corner.pixel(in: bitmap) == (corner == placement.corner ? .red : .blue), "\(corner)")
                }
            }

            @Test(arguments: [1, 2, 3] as [CGFloat])
            func `color masking and removing alpha keep the scale and pixel size`(scale: CGFloat) throws {
                let image = try CornerImage.make(corner: .red, rest: .clear, scale: scale)

                for result in try [#require(image.withColorMasked(.green, ColorRanges(.red))), image.withNoAlphaChannel()] {
                    #expect(result.scale == scale)
                    #expect(result.cgImage?.width == 40)
                    #expect(result.cgImage?.height == 20)
                }
            }

            @Test func `with color masked keeps other pixels of an image without an alpha channel`() throws {
                let source = try CornerImage.make(corner: .white, rest: .blue, opaque: true)
                let jpeg = try #require(source.jpegData(compressionQuality: 1).flatMap { UIImage(data: $0) })

                for image in [source, jpeg] {
                    let original = try RGBABitmap(rendering: image)
                    let bitmap = try RGBABitmap(rendering: #require(image.withColorMasked(.red, ColorRanges(.white, 10))))

                    #expect(CornerImage.Corner.topLeft.pixel(in: bitmap) == .red)
                    #expect(CornerImage.Corner.bottomRight.pixel(in: bitmap) == CornerImage.Corner.bottomRight.pixel(in: original))
                    #expect(CornerImage.Corner.bottomRight.pixel(in: bitmap).alpha == 255)
                }
            }

            @Test(arguments: [0.1, 0.25, 0.5, 0.75, 0.9] as [CGFloat])
            func `with color masked keeps translucent pixels that do not match`(opacity: CGFloat) throws {
                let image = try CornerImage.make(corner: .green.withAlphaComponent(opacity), rest: .white.withAlphaComponent(opacity))

                let original = try RGBABitmap(rendering: image)
                let bitmap = try RGBABitmap(rendering: #require(image.withColorMasked(.blue, ColorRanges(.red))))

                for corner in CornerImage.Corner.allCases {
                    #expect(corner.pixel(in: bitmap) == corner.pixel(in: original), "\(corner)")
                }
            }

            @Test func `with color masked compares translucent pixels by their own colour`() throws {
                let image = try CornerImage.make(corner: .white.withAlphaComponent(0.5), rest: .gray.withAlphaComponent(0.5))

                let white = try RGBABitmap(rendering: #require(image.withColorMasked(.blue, ColorRanges(.white))))
                // On black, translucent white looks like this grey.
                let gray = try RGBABitmap(rendering: #require(image.withColorMasked(.blue, ColorRanges(UIColor(white: 128.0 / 255, alpha: 1)))))

                let blue = RGBABitmap.Pixel(red: 0, green: 0, blue: 128, alpha: 128)
                #expect(CornerImage.Corner.topLeft.pixel(in: white) == blue)
                #expect(CornerImage.Corner.bottomRight.pixel(in: white) == RGBABitmap.Pixel(red: 64, green: 64, blue: 64, alpha: 128))
                #expect(CornerImage.Corner.topLeft.pixel(in: gray) == RGBABitmap.Pixel(red: 128, green: 128, blue: 128, alpha: 128))
                #expect(CornerImage.Corner.bottomRight.pixel(in: gray) == blue)
            }

            @Test(arguments: [UIColor.orange, .purple, .brown, .systemBlue, UIColor(white: 0.1, alpha: 1), UIColor(white: 0.3, alpha: 1), UIColor(white: 0.7, alpha: 1)])
            func `color ranges match the colour they were built from`(color: UIColor) throws {
                let image = try CornerImage.make(corner: color, rest: .white)

                let bitmap = try RGBABitmap(rendering: #require(image.withColorMasked(.red, ColorRanges(color))))

                #expect(CornerImage.Corner.topLeft.pixel(in: bitmap) == .red)
                #expect(CornerImage.Corner.bottomRight.pixel(in: bitmap) == .white)
            }

            @Test func `with color masked leaves no fringe on antialiased edges`() throws {
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                format.preferredRange = .standard
                let circle = UIGraphicsImageRenderer(size: CGSize(width: 61, height: 61), format: format).image { context in
                    UIColor.orange.setFill()
                    context.cgContext.fillEllipse(in: CGRect(x: 0.3, y: 0.7, width: 60, height: 59))
                }

                let original = try RGBABitmap(rendering: circle)
                let bitmap = try RGBABitmap(rendering: #require(circle.withColorMasked(.blue, ColorRanges(.orange))))

                #expect(bitmap.alphas == original.alphas)
                #expect(original.alphas.contains { (1 ..< 255).contains($0) })
                let pixels = (0 ..< bitmap.height).flatMap { y in (0 ..< bitmap.width).map { bitmap.pixel(x: $0, y: y) } }
                #expect(pixels.allSatisfy { $0 == RGBABitmap.Pixel(red: 0, green: 0, blue: $0.alpha, alpha: $0.alpha) })
            }

            @Test(arguments: ["minus", "heart.fill"])
            func `masked symbols cover the same pixels as the original`(name: String) throws {
                let symbol = try #require(UIImage(systemName: name)?.withTintColor(.red, renderingMode: .alwaysOriginal))
                let format = UIGraphicsImageRendererFormat()
                format.scale = symbol.scale
                let drawn = UIGraphicsImageRenderer(size: symbol.size, format: format).image { _ in symbol.draw(at: .zero) }

                let expected = try RGBABitmap(rendering: drawn)
                let actual = try RGBABitmap(rendering: #require(symbol.withColorMasked(.green, ColorRanges(.red))))

                #expect(actual.alphas == expected.alphas)
                #expect(expected.alphas.contains(255))
            }

            @Test func `with color masked keeps the wide colours of other pixels`() throws {
                let space = try #require(CGColorSpace(name: CGColorSpace.displayP3))
                let context = try #require(CGContext(
                    data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16,
                    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                ))
                try context.setFillColor(#require(CGColor(colorSpace: space, components: [1, 0, 0, 1])))
                context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
                let image = try UIImage(cgImage: #require(context.makeImage()))

                let masked = try #require(image.withColorMasked(.blue, ColorRanges(.white))?.cgImage)

                context.clear(CGRect(x: 0, y: 0, width: 4, height: 4))
                context.draw(masked, in: CGRect(x: 0, y: 0, width: 4, height: 4))
                let bytes = try #require(context.data).assumingMemoryBound(to: UInt8.self)
                #expect([bytes[0], bytes[1], bytes[2], bytes[3]] == [255, 0, 0, 255])
            }
        }
    #endif

#endif
