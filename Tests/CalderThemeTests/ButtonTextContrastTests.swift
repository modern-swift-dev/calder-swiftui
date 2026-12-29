#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderTheme
    import SwiftUI
    import Testing
    #if os(iOS)
        import UIKit
    #endif

    /// The text of buttons without a fill is legible on the default backgrounds.
    @MainActor struct ButtonTextContrastTests {
        enum TextVariant: String, CaseIterable {
            case secondary
            case secondaryDestructive
            case tertiary
            case tertiaryDestructive
            case link
            case linkDestructive

            var variant: ThemedButtonStyle.Variant {
                switch self {
                    case .secondary: .secondary()
                    case .secondaryDestructive: .secondary(destructive: true)
                    case .tertiary: .tertiary()
                    case .tertiaryDestructive: .tertiary(destructive: true)
                    case .link: .link()
                    case .linkDestructive: .link(destructive: true)
                }
            }
        }

        /// The default dark backgrounds, plain and grouped.
        private static var darkBackgrounds: [Color] {
            get throws {
                #if os(macOS)
                    let colors = ["#1E1E1E", "#2C2C2E", "#3A3A3C"]
                #elseif os(watchOS)
                    let colors = ["#000000", "#191919", "#262626"]
                #elseif os(visionOS)
                    // The default backgrounds are clear, so what is behind the text isn't known. A clear color counts as black.
                    let colors = ["#000000"]
                #else
                    let colors = ["#000000", "#1C1C1E", "#2C2C2E"]
                #endif
                return try colors.map { try #require(Color(rgb: $0)) }
            }
        }

        @Test(arguments: TextVariant.allCases)
        func `dark text has the minimum contrast along its gradient`(variant: TextVariant) throws {
            let contrast = try Self.lowestContrast(of: variant, over: Self.darkBackgrounds, scheme: .dark, contrast: .standard)

            #expect(contrast >= 4.5)
        }

        @Test(arguments: TextVariant.allCases)
        func `increased contrast raises the contrast of dark text`(variant: TextVariant) throws {
            let contrast = try Self.lowestContrast(of: variant, over: Self.darkBackgrounds, scheme: .dark, contrast: .increased)

            #expect(contrast >= 7)
        }

        @Test(arguments: TextVariant.allCases)
        func `light text keeps its contrast`(variant: TextVariant) throws {
            #expect(try Self.lowestContrast(of: variant, over: [.white], scheme: .light, contrast: .standard) >= 4.5)
            #expect(try Self.lowestContrast(of: variant, over: [.white], scheme: .light, contrast: .increased) >= 7)
        }

        @Test func `a custom dark color that is legible is used as it is`() throws {
            var definition = ThemeDefinition()
            definition.primary = ThemeColor(light: .black, dark: Color(red: 1, green: 0.8, blue: 0))

            let pixels = try Self.textPixels(of: .tertiary, scheme: .dark, contrast: .standard, definition: definition)

            #expect(try #require(pixels.first).isClose(to: .init(red: 255, green: 204, blue: 0, alpha: 255), tolerance: 6))
        }

        #if os(iOS)
            /// The system makes its dark backgrounds lighter in a sheet, which has the elevated level, and with increased contrast.
            @Test(arguments: TextVariant.allCases, [
                (UIUserInterfaceLevel.base, ColorSchemeContrast.standard), (.base, .increased), (.elevated, .standard), (.elevated, .increased)
            ])
            func `dark text has the minimum contrast on the system's backgrounds`(variant: TextVariant, setting: (UIUserInterfaceLevel, ColorSchemeContrast)) throws {
                let (level, contrast) = setting
                let height = 100
                let size = CGSize(width: 100, height: 300)
                let controller = UIHostingController(
                    rootView: Self.button(variant, height: height, scheme: .dark, contrast: contrast, definition: ThemeDefinition())
                )
                let window = UIWindow(frame: CGRect(origin: .zero, size: size))
                window.overrideUserInterfaceStyle = .dark
                window.traitOverrides.userInterfaceLevel = level
                window.traitOverrides.accessibilityContrast = contrast == .increased ? .high : .normal
                window.rootViewController = controller
                window.isHidden = false
                defer { window.isHidden = true }
                window.layoutIfNeeded()
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
                    controller.view.layer.render(in: context.cgContext)
                }
                let bitmap = try #require(image.cgImage.flatMap(RenderedBitmap.init(image:)))
                let safeArea = controller.view.safeAreaLayoutGuide.layoutFrame
                let rows = (Int(safeArea.midY) - height / 2 + 2 ..< Int(safeArea.midY) + height / 2 - 2)
                let backgrounds = [UIColor.systemBackground, .secondarySystemBackground, .tertiarySystemBackground].map {
                    Color(uiColor: $0.resolvedColor(with: controller.traitCollection))
                }

                let lowest = Self.lowestContrast(of: rows.map { bitmap.pixel(x: Int(safeArea.midX), y: $0) }, over: backgrounds)

                #expect(controller.traitCollection.userInterfaceLevel == level)
                #expect(try #require(lowest) >= (contrast == .increased ? 7 : 4.5))
            }
        #endif

        /// The lowest contrast of any row of the text with any of `backgrounds`.
        private static func lowestContrast(of variant: TextVariant, over backgrounds: [Color], scheme: ColorScheme, contrast: ColorSchemeContrast) throws -> Double {
            let pixels = try textPixels(of: variant, scheme: scheme, contrast: contrast, definition: ThemeDefinition())
            return try #require(lowestContrast(of: pixels, over: backgrounds))
        }

        /// The lowest contrast of any of `pixels` with any of `backgrounds`.
        private static func lowestContrast(of pixels: [RenderedBitmap.Pixel], over backgrounds: [Color]) -> Double? {
            pixels.flatMap { pixel in
                let text = Color(red: Double(pixel.red) / 255, green: Double(pixel.green) / 255, blue: Double(pixel.blue) / 255)
                return backgrounds.map { text.contrastRatio(with: $0) }
            }.min()
        }

        /// The color of a label that fills its frame, from top to bottom.
        private static func textPixels(of variant: TextVariant, scheme: ColorScheme, contrast: ColorSchemeContrast, definition: ThemeDefinition) throws -> [RenderedBitmap.Pixel] {
            let height = 100
            let button = button(variant, height: height, scheme: scheme, contrast: contrast, definition: definition)
            let bitmap = try #require(RenderedBitmap(rendering: button))
            let top = (bitmap.height - height) / 2
            return (top + 1 ..< top + height - 1).map { bitmap.pixel(x: bitmap.width / 2, y: $0) }
        }

        /// A button whose label is a rectangle, so that its text color can be read.
        private static func button(_ variant: TextVariant, height: Int, scheme: ColorScheme, contrast: ColorSchemeContrast, definition: ThemeDefinition) -> some View {
            Button(action: {}, label: { Rectangle().frame(width: 20, height: CGFloat(height)) })
                .applyThemedStyle(variant: variant.variant)
                .environment(\.themeDefinition, definition)
                .environment(\.colorScheme, scheme)
                .environment(\._colorSchemeContrast, contrast)
        }
    }
#endif
