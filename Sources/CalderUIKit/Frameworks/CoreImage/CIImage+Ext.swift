#if canImport(Darwin)
    #if !os(watchOS)
        import CoreImage
        import Foundation

        #if canImport(UIKit)
            import UIKit
        #endif

        // MARK: Encoding
        private extension CIImage {

            /// The color space to encode `image` in: its own RGB color space, which keeps wide-gamut colors, or sRGB.
            ///
            /// Device RGB also becomes sRGB: it has no profile, and HEIF can't be encoded without one.
            static func outputColorSpace(for image: CIImage) -> CGColorSpace? {
                if let colorSpace = image.colorSpace, colorSpace.model == .rgb, colorSpace.supportsOutput, colorSpace != CGColorSpaceCreateDeviceRGB() {
                    return colorSpace
                }
                return CGColorSpace(name: CGColorSpace.sRGB)
            }

            /// Returns `image` on a white background, for a format without transparency.
            ///
            /// Core Image blends linear values; the tone curves make translucent pixels look like those of
            /// `UIImage.jpegData(compressionQuality:)`, which blends gamma-encoded ones.
            static func onWhite(_ image: CIImage) -> CIImage {
                image.applyingFilter("CILinearToSRGBToneCurve")
                    .composited(over: CIImage(color: .white).cropped(to: image.extent))
                    .applyingFilter("CISRGBToneCurveToLinear")
                    .settingProperties(image.properties)
            }
        }

        // MARK: HEIF
        public extension CIImage {

            /// Converts image `Data` to HEIF format.
            /// - Parameters:
            ///   - data: The input image data.
            /// - Returns: The HEIF image data, or `nil` if conversion fails.
            static func toHeif(data: Data) -> Data? {
                guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                    return nil
                }
                return toHeif(image: image)
            }

            #if canImport(UIKit)
                /// Converts a `UIImage` to HEIF format, encoding it once with its orientation applied.
                /// - Parameters:
                ///   - uiImage: The input `UIImage`.
                /// - Returns: The HEIF image data, or `nil` if conversion fails.
                static func toHeif(uiImage: UIImage) -> Data? {
                    upright(uiImage).flatMap { toHeif(image: $0) }
                }

                /// Returns a Core Image version of `uiImage` with its orientation applied, or `nil` when it has no image data.
                ///
                /// The properties are `metadata`, or those of the image itself when it is `nil`, without an
                /// orientation: the pixels are upright, so a viewer must not rotate them again.
                private static func upright(_ uiImage: UIImage, metadata: NSDictionary? = nil) -> CIImage? {
                    guard let image = uiImage.ciImage ?? CIImage(image: uiImage) else {
                        return nil
                    }
                    let orientation: CGImagePropertyOrientation = switch uiImage.imageOrientation {
                        case .up: .up
                        case .upMirrored: .upMirrored
                        case .down: .down
                        case .downMirrored: .downMirrored
                        case .left: .left
                        case .leftMirrored: .leftMirrored
                        case .right: .right
                        case .rightMirrored: .rightMirrored
                        @unknown default: .up
                    }
                    var properties: [AnyHashable: Any] = image.properties
                    if let metadata = metadata as? [AnyHashable: Any] {
                        properties = metadata
                    }
                    properties[kCGImagePropertyOrientation as String] = nil
                    if var tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [AnyHashable: Any] {
                        tiff[kCGImagePropertyTIFFOrientation as String] = nil
                        properties[kCGImagePropertyTIFFDictionary as String] = tiff
                    }
                    return image.oriented(orientation).settingProperties(properties)
                }
            #endif

            /// Converts a `CIImage` to HEIF format.
            ///
            /// The result has the image's own RGB color space, or sRGB when the image has none.
            /// - Parameters:
            ///   - image: The input `CIImage`.
            /// - Returns: The HEIF image data, or `nil` if conversion fails.
            static func toHeif(image: CIImage) -> Data? {
                autoreleasepool {
                    guard let colorSpace = outputColorSpace(for: image) else {
                        return nil
                    }
                    let context = CIContext()
                    defer { context.clearCaches() }
                    return context.heifRepresentation(of: image, format: .RGBAf, colorSpace: colorSpace, options: [:])
                }
            }

            /// Writes image `Data` to a HEIF file.
            /// - Parameters:
            ///   - data: The input image data.
            /// - Throws: ``WriteError/encodingFailed`` if the data isn't an image or can't be encoded as HEIF, or an
            ///   error if writing the file fails.
            /// - Returns: The `URL` of the written HEIF file.
            static func writeHeif(data: Data) throws -> URL {
                guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                    throw WriteError.encodingFailed
                }

                return try writeHeif(image: image)
            }

            #if canImport(UIKit)
                /// Writes a `UIImage` to a HEIF file, encoding it once with its orientation applied.
                /// - Parameters:
                ///   - uiImage: The input `UIImage`.
                /// - Throws: ``WriteError/encodingFailed`` if the image can't be encoded as HEIF, or an error if
                ///   writing the file fails.
                /// - Returns: The `URL` of the written HEIF file.
                static func writeHeif(uiImage: UIImage) throws -> URL {
                    guard let image = upright(uiImage) else {
                        throw WriteError.encodingFailed
                    }
                    return try writeHeif(image: image)
                }

                /// Writes a `UIImage` with metadata to a HEIF file.
                /// - Parameters:
                ///   - image: The input `UIImage`.
                ///   - metadata: The image metadata as an `NSDictionary`. An orientation in it is ignored: the orientation
                ///     of `image` is applied to the pixels.
                /// - Throws: ``WriteError/encodingFailed`` if the image has no image data or can't be encoded as HEIF,
                ///   or an error if writing the file fails.
                /// - Returns: The `URL` of the written HEIF file.
                static func writeHeif(image: UIImage, metadata: NSDictionary) throws -> URL {
                    guard let image = upright(image, metadata: metadata) else {
                        throw WriteError.encodingFailed
                    }
                    return try writeHeif(image: image)
                }
            #endif

            /// Writes a `CIImage` to a HEIF file.
            ///
            /// The result has the image's own RGB color space, or sRGB when the image has none.
            /// - Parameters:
            ///   - image: The input `CIImage`.
            /// - Throws: ``WriteError/encodingFailed`` if the sRGB color space is unavailable, or an error if encoding or
            ///   writing the file fails.
            /// - Returns: The `URL` of the written HEIF file.
            static func writeHeif(image: CIImage) throws -> URL {
                guard let colorSpace = outputColorSpace(for: image) else {
                    throw WriteError.encodingFailed
                }
                return try autoreleasepool {
                    let fileUrl = URL.applicativeCacheDirectory.appendingPathComponent("\(UUID().uuidString).heif")
                    let context = CIContext()
                    defer { context.clearCaches() }
                    try context.writeHEIFRepresentation(of: image, to: fileUrl, format: .RGBAf, colorSpace: colorSpace, options: [:])
                    return fileUrl
                }
            }
        }

        // MARK: Errors
        public extension CIImage {

            /// An error thrown when an image cannot be written to a file.
            enum WriteError: Swift.Error {
                /// The image could not be encoded, so no file was written.
                case encodingFailed
            }
        }

        // MARK: PNGs
        public extension CIImage {

            /// Converts image `Data` to PNG format.
            /// - Parameter data: The input image data.
            /// - Returns: The PNG image data, or `nil` if conversion fails.
            static func toPNG(data: Data) -> Data? {
                guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                    return nil
                }
                return toPNG(image: image)
            }

            #if canImport(UIKit)
                /// Converts a `UIImage` to PNG format.
                /// - Parameter uiImage: The input `UIImage`.
                /// - Returns: The PNG image data, or `nil` if conversion fails.
                static func toPNG(uiImage: UIImage) -> Data? {
                    uiImage.pngData()
                }

                /// Converts a `UIImage` with metadata to PNG format.
                /// - Parameters:
                ///   - image: The input `UIImage`.
                ///   - metadata: The image metadata as an `NSDictionary`. An orientation in it is ignored: the orientation
                ///     of `image` is applied to the pixels.
                /// - Returns: The PNG image data, or `nil` if conversion fails.
                static func toPNG(image: UIImage, metadata: NSDictionary) -> Data? {
                    guard let image = upright(image, metadata: metadata) else {
                        return nil
                    }
                    return toPNG(image: image)
                }
            #endif

            /// Converts a `CIImage` to PNG format, with 8 bits per channel.
            ///
            /// The result has the image's own RGB color space, or sRGB when the image has none.
            /// - Parameter image: The input `CIImage`.
            /// - Returns: The PNG image data, or `nil` if conversion fails.
            static func toPNG(image: CIImage) -> Data? {
                autoreleasepool {
                    guard let colorSpace = outputColorSpace(for: image) else {
                        return nil
                    }
                    let context = CIContext()
                    defer { context.clearCaches() }
                    return context.pngRepresentation(of: image, format: .RGBA8, colorSpace: colorSpace)
                }
            }

            /// Writes image `Data` to a PNG file.
            /// - Parameters:
            ///   - data: The input image data.
            /// - Throws: ``WriteError/encodingFailed`` if the data isn't an image, or an error if writing fails.
            /// - Returns: The `URL` of the written PNG file.
            static func writePNG(data: Data) throws -> URL {
                guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                    throw WriteError.encodingFailed
                }

                return try writePNG(image: image)
            }

            #if canImport(UIKit)
                /// Writes a `UIImage` to a PNG file.
                /// - Parameter uiImage: The input `UIImage`.
                /// - Throws: ``WriteError/encodingFailed`` if the image cannot be encoded as PNG, for example when it
                ///   has no image data, or an error if writing the file fails.
                /// - Returns: The `URL` of the written PNG file.
                static func writePNG(uiImage: UIImage) throws -> URL {
                    try autoreleasepool {
                        guard let data = uiImage.pngData() else {
                            throw WriteError.encodingFailed
                        }
                        let fileUrl = URL.applicativeCacheDirectory.appendingPathComponent("\(UUID().uuidString).png")
                        try data.write(to: fileUrl, options: .atomic)
                        return fileUrl
                    }
                }

                /// Writes a `UIImage` with metadata to a PNG file.
                /// - Parameters:
                ///   - image: The input `UIImage`.
                ///   - metadata: The image metadata as an `NSDictionary`. An orientation in it is ignored: the orientation
                ///     of `image` is applied to the pixels.
                /// - Throws: ``WriteError/encodingFailed`` if the image has no image data, or an error if writing fails.
                /// - Returns: The `URL` of the written PNG file.
                static func writePNG(image: UIImage, metadata: NSDictionary) throws -> URL {
                    guard let image = upright(image, metadata: metadata) else {
                        throw WriteError.encodingFailed
                    }
                    return try writePNG(image: image)
                }
            #endif

            /// Writes a `CIImage` to a PNG file, with 8 bits per channel.
            ///
            /// The result has the image's own RGB color space, or sRGB when the image has none.
            /// - Parameters:
            ///   - image: The input `CIImage`.
            /// - Throws: ``WriteError/encodingFailed`` if the sRGB color space is unavailable, or an error if encoding or
            ///   writing fails.
            /// - Returns: The `URL` of the written PNG file.
            static func writePNG(image: CIImage) throws -> URL {
                guard let colorSpace = outputColorSpace(for: image) else {
                    throw WriteError.encodingFailed
                }

                return try autoreleasepool {
                    let fileUrl = URL.applicativeCacheDirectory.appendingPathComponent("\(UUID().uuidString).png")
                    let context = CIContext()
                    defer { context.clearCaches() }
                    try context.writePNGRepresentation(of: image, to: fileUrl, format: .RGBA8, colorSpace: colorSpace)
                    return fileUrl
                }
            }
        }

        // MARK: Jpeg
        public extension CIImage {

            /// Converts image `Data` to JPEG format.
            /// - Parameters:
            ///   - data: The input image data.
            ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
            /// - Returns: The JPEG image data, or `nil` if conversion fails.
            static func toJpeg(data: Data, compression: CGFloat = 0.9) -> Data? {
                guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                    return nil
                }
                return toJpeg(image: image, compression: compression)
            }

            #if canImport(UIKit)
                /// Converts a `UIImage` to JPEG format.
                /// - Parameters:
                ///   - uiImage: The input `UIImage`.
                ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
                /// - Returns: The JPEG image data, or `nil` if conversion fails.
                static func toJpeg(uiImage: UIImage, compression: CGFloat = 0.9) -> Data? {
                    uiImage.jpegData(compressionQuality: compression)
                }

                /// Converts a `UIImage` with metadata to JPEG format.
                /// - Parameters:
                ///   - image: The input `UIImage`.
                ///   - metadata: The image metadata as an `NSDictionary`. An orientation in it is ignored: the orientation
                ///     of `image` is applied to the pixels.
                ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
                /// - Returns: The JPEG image data, or `nil` if conversion fails.
                static func toJpeg(image: UIImage, metadata: NSDictionary, compression: CGFloat = 0.9) -> Data? {
                    guard let image = upright(image, metadata: metadata) else {
                        return nil
                    }
                    return toJpeg(image: image, compression: compression)
                }
            #endif

            /// Converts a `CIImage` to JPEG format.
            ///
            /// The result has the image's own RGB color space, or sRGB when the image has none. Transparent areas become
            /// white.
            /// - Parameters:
            ///   - image: The input `CIImage`.
            ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
            /// - Returns: The JPEG image data, or `nil` if conversion fails.
            static func toJpeg(image: CIImage, compression: CGFloat = 0.9) -> Data? {
                guard let colorSpace = outputColorSpace(for: image) else {
                    return nil
                }
                return autoreleasepool {
                    let context = CIContext()
                    defer { context.clearCaches() }
                    return context.jpegRepresentation(of: onWhite(image), colorSpace: colorSpace, options: [
                        CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): compression
                    ])
                }
            }

            /// Writes image `Data` to a JPEG file.
            /// - Parameters:
            ///   - data: The input image data.
            ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
            /// - Throws: ``WriteError/encodingFailed`` if the data isn't an image, or an error if writing fails.
            /// - Returns: The `URL` of the written JPEG file.
            static func writeJpeg(data: Data, compression: CGFloat = 0.9) throws -> URL {
                guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
                    throw WriteError.encodingFailed
                }

                return try writeJpeg(image: image, compression: compression)
            }

            #if canImport(UIKit)
                /// Writes a `UIImage` to a JPEG file.
                /// - Parameters:
                ///   - uiImage: The input `UIImage`.
                ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
                /// - Throws: ``WriteError/encodingFailed`` if the image cannot be encoded as JPEG, for example when it
                ///   has no image data, or an error if writing the file fails.
                /// - Returns: The `URL` of the written JPEG file.
                static func writeJpeg(uiImage: UIImage, compression: CGFloat = 0.9) throws -> URL {
                    try autoreleasepool {
                        guard let data = uiImage.jpegData(compressionQuality: compression) else {
                            throw WriteError.encodingFailed
                        }
                        let fileUrl = URL.applicativeCacheDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
                        try data.write(to: fileUrl, options: .atomic)
                        return fileUrl
                    }
                }

                /// Writes a `UIImage` with metadata to a JPEG file.
                /// - Parameters:
                ///   - image: The input `UIImage`.
                ///   - metadata: The image metadata as an `NSDictionary`. An orientation in it is ignored: the orientation
                ///     of `image` is applied to the pixels.
                ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
                /// - Throws: ``WriteError/encodingFailed`` if the image has no image data, or an error if writing fails.
                /// - Returns: The `URL` of the written JPEG file.
                static func writeJpeg(image: UIImage, metadata: NSDictionary, compression: CGFloat = 0.9) throws -> URL {
                    guard let image = upright(image, metadata: metadata) else {
                        throw WriteError.encodingFailed
                    }
                    return try writeJpeg(image: image, compression: compression)
                }
            #endif

            /// Writes a `CIImage` to a JPEG file.
            ///
            /// The result has the image's own RGB color space, or sRGB when the image has none. Transparent areas become
            /// white.
            /// - Parameters:
            ///   - image: The input `CIImage`.
            ///   - compression: The compression quality (0.0 to 1.0). Defaults to 0.9.
            /// - Throws: ``WriteError/encodingFailed`` if the sRGB color space is unavailable, or an error if encoding or
            ///   writing fails.
            /// - Returns: The `URL` of the written JPEG file.
            static func writeJpeg(image: CIImage, compression: CGFloat = 0.9) throws -> URL {
                guard let colorSpace = outputColorSpace(for: image) else {
                    throw WriteError.encodingFailed
                }

                return try autoreleasepool {

                    let fileUrl = URL.applicativeCacheDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
                    let context = CIContext()
                    defer { context.clearCaches() }
                    try context.writeJPEGRepresentation(of: onWhite(image), to: fileUrl, colorSpace: colorSpace, options: [
                        CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): compression
                    ])
                    return fileUrl

                }
            }
        }
    #endif

#endif
