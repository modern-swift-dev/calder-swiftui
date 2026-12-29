#if canImport(SwiftUI) && !os(watchOS)
    @testable import CalderTheme
    import CalderUIKit
    import CoreGraphics
    import SwiftUI
    import Testing
    #if os(macOS)
        import Vision
    #endif

    @MainActor struct BarcodeGeneratorViewLayoutTests {
        /// The width of the narrowest iPhone in portrait.
        private let phoneWidth: CGFloat = 320

        #if os(macOS)
            /// Vision can't detect barcodes in Simulator, so the codes are decoded on macOS, at the scales of iPhone displays.
            @Test(arguments: [BarcodeGenerator.code128, .qr, .pdf417], [CGFloat(2), 3])
            func `a generated code can be scanned at an iPhone's portrait width`(type: BarcodeGenerator, displayScale: CGFloat) async throws {
                let view = try await generatedView(code: "http://google.ca", type: type)
                    .frame(width: phoneWidth, height: 568)
                    .background(.white)

                #expect(try payloads(in: render(view, scale: displayScale)) == ["http://google.ca"])
            }

            private func payloads(in image: CGImage) throws -> [String] {
                let request = VNDetectBarcodesRequest()
                try VNImageRequestHandler(cgImage: image).perform([request])
                return (request.results ?? []).compactMap(\.payloadStringValue)
            }
        #endif

        @Test func `a square frame gives a QR code of that size`() async throws {
            let image = try await render(generatedView(code: "calder", type: .qr).frame(width: 200, height: 200), scale: 1)

            #expect(try opaqueSize(of: image) == CGSize(width: 200, height: 200))
        }

        @Test func `a long QR code stays inside its frame`() async throws {
            let code = String(repeating: "calder", count: 20)
            let image = try await render(
                generatedView(code: code, type: .qr).frame(width: 200, height: 200).frame(width: 400, height: 400),
                scale: 1
            )

            #expect(try opaqueSize(of: image) == CGSize(width: 200, height: 200))
        }

        @Test func `a code keeps its proportions in a frame of another shape`() async throws {
            let image = try await render(generatedView(code: "calder", type: .qr).frame(width: 300, height: 100), scale: 1)

            #expect(try opaqueSize(of: image) == CGSize(width: 100, height: 100))
        }

        @Test func `a code too dense for its space is still drawn whole`() async throws {
            let code = String(repeating: "calder", count: 20)
            let image = try await render(
                generatedView(code: code, type: .code128).frame(width: phoneWidth, height: 200).frame(width: 2 * phoneWidth, height: 200),
                scale: 1
            )

            #expect(try opaqueSize(of: image).width == phoneWidth)
        }

        private func generatedView(code: String, type: BarcodeGenerator) async -> BarcodeGeneratorView {
            let model = BarcodeGeneratorView.Model(code: code, generator: type)
            await model.generate()
            return BarcodeGeneratorView(model: model)
        }

        private func render(_ view: some View, scale: CGFloat) throws -> CGImage {
            let renderer = ImageRenderer(content: view)
            renderer.scale = scale
            return try #require(renderer.cgImage)
        }

        /// The size of the smallest rectangle that contains every opaque pixel of `image`.
        private func opaqueSize(of image: CGImage) throws -> CGSize {
            let width = image.width
            let height = image.height
            var alpha = [UInt8](repeating: 0, count: width * height)
            let context = try #require(CGContext(
                data: &alpha,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
            ))
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            let opaque = alpha.indices.filter { alpha[$0] > 127 }
            let columns = opaque.map { $0 % width }
            let rows = opaque.map { $0 / width }
            let left = try #require(columns.min())
            let right = try #require(columns.max())
            let top = try #require(rows.min())
            let bottom = try #require(rows.max())
            return CGSize(width: right - left + 1, height: bottom - top + 1)
        }
    }
#endif
