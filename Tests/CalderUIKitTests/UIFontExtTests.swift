#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if canImport(UIKit) && !os(watchOS)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit

        @MainActor struct UIFontExtTests {

            /// The default content size, at which scaled fonts keep their size, without the Bold Text setting.
            private static let large = UITraitCollection { traits in
                traits.preferredContentSizeCategory = .large
                traits.legibilityWeight = .regular
            }

            /// The font's weight, rounded because fonts store it with varying precision. Regular italic fonts store none.
            private func weight(of font: UIFont) -> CGFloat {
                let traits = font.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
                let weight = traits?[.weight] as? CGFloat ?? 0
                return (weight * 100).rounded() / 100
            }

            // MARK: - scaledSystemFont Tests

            @Test(arguments: [
                (UIFont.Weight.ultraLight, -0.8),
                (.thin, -0.6),
                (.light, -0.4),
                (.regular, 0),
                (.medium, 0.23),
                (.semibold, 0.3),
                (.bold, 0.4),
                (.heavy, 0.56),
                (.black, 0.62)
            ])
            func `scaled system font keeps its weight with and without italic`(weight: UIFont.Weight, expected: CGFloat) {
                let upright = UIFont.scaledSystemFont(ofSize: 16, weight: weight, compatibleWith: Self.large)
                let italic = UIFont.scaledSystemFont(ofSize: 16, weight: weight, traits: .traitItalic, compatibleWith: Self.large)

                #expect(self.weight(of: upright) == expected)
                #expect(!upright.fontDescriptor.symbolicTraits.contains(.traitItalic))
                #expect(self.weight(of: italic) == expected)
                #expect(italic.fontDescriptor.symbolicTraits.contains(.traitItalic))
            }

            @Test(arguments: [
                (UIFont.Weight.light, -0.4),
                (.regular, 0),
                (.medium, 0.23),
                (.semibold, 0.3),
                (.bold, 0.4),
                (.heavy, 0.56),
                // The monospaced system font has no lighter or heavier weights.
                (.thin, -0.4),
                (.black, 0.56)
            ])
            func `scaled system font keeps its weight when monospaced`(weight: UIFont.Weight, expected: CGFloat) {
                let font = UIFont.scaledSystemFont(ofSize: 16, weight: weight, traits: .traitMonoSpace, compatibleWith: Self.large)

                #expect(self.weight(of: font) == expected)
                #expect(font.fontDescriptor.symbolicTraits.contains(.traitMonoSpace))
            }

            @Test func `scaled system font combines bold and italic traits`() {
                let font = UIFont.scaledSystemFont(ofSize: 16, traits: [.traitBold, .traitItalic], compatibleWith: Self.large)

                #expect(font.fontDescriptor.symbolicTraits.isSuperset(of: [.traitBold, .traitItalic]))
            }

            #if !os(tvOS) // tvOS has a single text size.
                @Test func `scaled system font follows the content size`() {
                    let large = UIFont.scaledSystemFont(ofSize: 16, weight: .bold, traits: .traitItalic, compatibleWith: Self.large)
                    let small = UIFont.scaledSystemFont(
                        ofSize: 16,
                        weight: .bold,
                        traits: .traitItalic,
                        compatibleWith: UITraitCollection(preferredContentSizeCategory: .extraSmall)
                    )

                    #expect(large.pointSize == 16)
                    #expect(small.pointSize < 16)
                }
            #endif

            // MARK: - scaledFont Tests

            @Test(arguments: [
                ("Helvetica-Bold", UIFontDescriptor.SymbolicTraits.traitItalic, "Helvetica-BoldOblique"),
                ("Helvetica-Oblique", .traitBold, "Helvetica-BoldOblique"),
                ("Helvetica", .traitItalic, "Helvetica-Oblique"),
                ("Helvetica-Bold", UIFontDescriptor.SymbolicTraits(), "Helvetica-Bold"),
                // Named fonts only have regular and bold variants with traits.
                ("AvenirNext-DemiBold", .traitItalic, "AvenirNext-BoldItalic"),
                ("AvenirNext-Medium", .traitItalic, "AvenirNext-Italic")
            ])
            func `scaled font adds traits to a named font`(name: String, traits: UIFontDescriptor.SymbolicTraits, expected: String) throws {
                let base = try #require(UIFont(name: name, size: 16))

                let font = UIFont.scaledFont(base: base, traits: traits, compatibleWith: Self.large)

                #expect(font.fontName == expected)
                #expect(font.pointSize == 16)
            }

            @Test func `scaled font keeps a named font without a variant for the traits`() throws {
                let base = try #require(UIFont(name: "Helvetica-Bold", size: 16))

                let font = UIFont.scaledFont(base: base, traits: .traitCondensed, compatibleWith: Self.large)

                #expect(font.fontName == "Helvetica-Bold")
            }
        }
    #endif

#endif
