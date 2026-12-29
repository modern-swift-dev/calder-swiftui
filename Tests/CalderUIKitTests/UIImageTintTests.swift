#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if canImport(UIKit) && !os(watchOS)
        import CalderUIKit
        import CoreGraphics
        import Foundation
        import Testing
        import UIKit

        @MainActor struct UIImageTintTests {

            /// Helper to create a simple test image
            private func createTestImage(size: CGSize = CGSize(width: 100, height: 100), color: UIColor = .white) -> UIImage {
                color.asImage(size)
            }

            // MARK: - tint Tests

            @Test func `tint with red color`() {
                let image = createTestImage()
                let tintedImage = image.tint(.red)
                #expect(tintedImage != nil)
                if let tinted = tintedImage {
                    #expect(tinted.size.width == 100)
                    #expect(tinted.size.height == 100)
                }
            }

            @Test func `tint with blue color`() {
                let image = createTestImage()
                let tintedImage = image.tint(.blue)
                #expect(tintedImage != nil)
            }

            @Test func `tint with transparent color`() {
                let image = createTestImage()
                let tintedImage = image.tint(.clear)
                #expect(tintedImage != nil)
            }

            @Test func `tint small image`() {
                let image = createTestImage(size: CGSize(width: 10, height: 10))
                let tintedImage = image.tint(.green)
                #expect(tintedImage != nil)
                if let tinted = tintedImage {
                    #expect(tinted.size.width == 10)
                    #expect(tinted.size.height == 10)
                }
            }

            // MARK: - tintGradient Tests

            @Test func `tint gradient vertical`() {
                let image = createTestImage()
                let gradientImage = image.tintGradient(colors: [.red, .blue], vertical: true)
                #expect(gradientImage.size.width == 100)
                #expect(gradientImage.size.height == 100)
            }

            @Test func `tint gradient horizontal`() {
                let image = createTestImage()
                let gradientImage = image.tintGradient(colors: [.green, .yellow], vertical: false)
                #expect(gradientImage.size.width == 100)
                #expect(gradientImage.size.height == 100)
            }

            @Test func `tint gradient three colors`() {
                let image = createTestImage()
                let gradientImage = image.tintGradient(colors: [.red, .green, .blue])
                #expect(gradientImage.size.width == 100)
            }

            @Test func `tint gradient small image`() {
                let image = createTestImage(size: CGSize(width: 20, height: 20))
                let gradientImage = image.tintGradient(colors: [.purple, .orange])
                #expect(gradientImage.size.width == 20)
                #expect(gradientImage.size.height == 20)
            }

            @Test func `tint gradient keeps the image scale`() {
                let format = UIGraphicsImageRendererFormat()
                format.scale = 2
                let image = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10), format: format).image { context in
                    UIColor.white.setFill()
                    context.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
                }
                #expect(image.tintGradient(colors: [.red, .blue]).scale == 2)
            }

            @Test func `tint and tint gradient of an empty image return empty images`() {
                let empty = UIImage()
                #expect(empty.tint(.red) == nil)
                #expect(empty.tintGradient(colors: [.red, .blue]).size == .zero)
            }

            @Test func `tint gradient default vertical`() {
                let image = createTestImage()
                let gradientImage = image.tintGradient(colors: [.cyan, .magenta])
                #expect(gradientImage.size.width == 100)
            }

            // MARK: - Pixels

            /// The tints that must cover the same pixels: a colour and a gradient of that one colour.
            enum Tint: CaseIterable {
                case color
                case gradient

                func apply(to image: UIImage) throws -> UIImage {
                    switch self {
                        case .color: try #require(image.tint(.green))
                        case .gradient: image.tintGradient(colors: [.green, .green])
                    }
                }
            }

            @Test(arguments: Tint.allCases, CornerImage.placements)
            func `tints keep the orientation`(tint: Tint, placement: CornerImage.Placement) throws {
                let image = try CornerImage.make(corner: .white, rest: .clear, orientation: placement.orientation)

                let bitmap = try RGBABitmap(rendering: tint.apply(to: image))

                #expect(bitmap.width == placement.width)
                #expect(bitmap.height == placement.height)
                for corner in CornerImage.Corner.allCases {
                    #expect(corner.pixel(in: bitmap) == (corner == placement.corner ? .green : .clear), "\(corner)")
                }
            }

            @Test(arguments: Tint.allCases, ["minus", "heart.fill", "arrow.right"])
            func `tinted symbols cover the same pixels as the original`(tint: Tint, name: String) throws {
                let symbol = try #require(UIImage(systemName: name))
                // The symbol as UIKit draws it.
                let format = UIGraphicsImageRendererFormat()
                format.scale = symbol.scale
                let drawn = UIGraphicsImageRenderer(size: symbol.size, format: format).image { _ in symbol.draw(at: .zero) }

                let expected = try RGBABitmap(rendering: drawn)
                let actual = try RGBABitmap(rendering: tint.apply(to: symbol))

                #expect(actual.width == expected.width)
                #expect(actual.height == expected.height)
                #expect(expected.alphas.contains(255))
                #expect(actual.alphas == expected.alphas)
            }

            @Test(arguments: Tint.allCases, [1, 2, 3] as [CGFloat])
            func `tints keep the scale and pixel size`(tint: Tint, scale: CGFloat) throws {
                let image = try CornerImage.make(corner: .white, rest: .white, scale: scale)

                let tinted = try tint.apply(to: image)

                #expect(tinted.scale == scale)
                #expect(tinted.cgImage?.width == 40)
                #expect(tinted.cgImage?.height == 20)
            }

            @Test(arguments: Tint.allCases)
            func `tints cover an image without an alpha channel fully`(tint: Tint) throws {
                let source = try CornerImage.make(corner: .white, rest: .blue, opaque: true)
                let jpeg = try #require(source.jpegData(compressionQuality: 1).flatMap { UIImage(data: $0) })

                let bitmap = try RGBABitmap(rendering: tint.apply(to: jpeg))

                for corner in CornerImage.Corner.allCases {
                    #expect(corner.pixel(in: bitmap) == .green, "\(corner)")
                }
            }

            @Test func `tints keep the opacity of translucent pixels`() throws {
                let image = try CornerImage.make(corner: .white.withAlphaComponent(0.5), rest: .white)

                for tint in Tint.allCases {
                    let bitmap = try RGBABitmap(rendering: tint.apply(to: image))
                    #expect(CornerImage.Corner.topLeft.pixel(in: bitmap) == RGBABitmap.Pixel(red: 0, green: 128, blue: 0, alpha: 128))
                }
            }

            @Test(arguments: [UIImage.Orientation.up, .right, .downMirrored])
            func `a vertical gradient starts at the top`(orientation: UIImage.Orientation) throws {
                let image = try CornerImage.make(corner: .white, rest: .white, orientation: orientation)

                let bitmap = try RGBABitmap(rendering: image.tintGradient(colors: [.red, .blue]))

                let top = bitmap.pixel(x: bitmap.width / 2, y: 0)
                let bottom = bitmap.pixel(x: bitmap.width / 2, y: bitmap.height - 1)
                #expect(top.red > 230 && top.blue < 25, "\(top)")
                #expect(bottom.blue > 230 && bottom.red < 25, "\(bottom)")
            }

            @Test func `a horizontal gradient starts at the left`() throws {
                let image = try CornerImage.make(corner: .white, rest: .white, orientation: .right)

                let bitmap = try RGBABitmap(rendering: image.tintGradient(colors: [.red, .blue], vertical: false))

                let left = bitmap.pixel(x: 0, y: bitmap.height / 2)
                let right = bitmap.pixel(x: bitmap.width - 1, y: bitmap.height / 2)
                #expect(left.red > 230 && left.blue < 25, "\(left)")
                #expect(right.blue > 230 && right.red < 25, "\(right)")
            }
        }
    #endif

#endif
