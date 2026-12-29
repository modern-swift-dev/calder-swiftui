#if canImport(SwiftUI)
    #if canImport(UIKit) && !os(watchOS)
        import SwiftUI
        import UIKit

        public extension Color {

            // MARK: - System Gray Colors

            /// A gray color that adapts to the current appearance.
            /// Equivalent to UIColor.systemGray
            static var systemGray: Color {
                Color(uiColor: .systemGray)
            }

            #if os(tvOS)
                /// A secondary gray color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemGray2`, so this uses iOS's light (`#AEAEB2`) and dark (`#636366`) values.
                static let systemGray2 = adaptive(light: srgb(0xAE, 0xAE, 0xB2, 1), dark: srgb(0x63, 0x63, 0x66, 1))

                /// A tertiary gray color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemGray3`, so this uses iOS's light (`#C7C7CC`) and dark (`#48484A`) values.
                static let systemGray3 = adaptive(light: srgb(0xC7, 0xC7, 0xCC, 1), dark: srgb(0x48, 0x48, 0x4A, 1))

                /// A quaternary gray color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemGray4`, so this uses iOS's light (`#D1D1D6`) and dark (`#3A3A3C`) values.
                static let systemGray4 = adaptive(light: srgb(0xD1, 0xD1, 0xD6, 1), dark: srgb(0x3A, 0x3A, 0x3C, 1))

                /// A quinary gray color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemGray5`, so this uses iOS's light (`#E5E5EA`) and dark (`#2C2C2E`) values.
                static let systemGray5 = adaptive(light: srgb(0xE5, 0xE5, 0xEA, 1), dark: srgb(0x2C, 0x2C, 0x2E, 1))

                /// A senary gray color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemGray6`, so this uses iOS's light (`#F2F2F7`) and dark (`#1C1C1E`) values.
                static let systemGray6 = adaptive(light: srgb(0xF2, 0xF2, 0xF7, 1), dark: srgb(0x1C, 0x1C, 0x1E, 1))
            #else
                /// A secondary gray color that adapts to the current appearance.
                /// Equivalent to UIColor.systemGray2
                static var systemGray2: Color {
                    Color(uiColor: .systemGray2)
                }

                /// A tertiary gray color that adapts to the current appearance.
                /// Equivalent to UIColor.systemGray3
                static var systemGray3: Color {
                    Color(uiColor: .systemGray3)
                }

                /// A quaternary gray color that adapts to the current appearance.
                /// Equivalent to UIColor.systemGray4
                static var systemGray4: Color {
                    Color(uiColor: .systemGray4)
                }

                /// A quinary gray color that adapts to the current appearance.
                /// Equivalent to UIColor.systemGray5
                static var systemGray5: Color {
                    Color(uiColor: .systemGray5)
                }

                /// A senary gray color that adapts to the current appearance.
                /// Equivalent to UIColor.systemGray6
                static var systemGray6: Color {
                    Color(uiColor: .systemGray6)
                }
            #endif

            // MARK: - Label Colors

            /// The primary label color that adapts to the current appearance.
            /// Use for primary text content.
            /// Equivalent to UIColor.label
            static var label: Color {
                Color(uiColor: .label)
            }

            /// The secondary label color that adapts to the current appearance.
            /// Use for secondary text content with less emphasis.
            /// Equivalent to UIColor.secondaryLabel
            static var secondaryLabel: Color {
                Color(uiColor: .secondaryLabel)
            }

            /// The tertiary label color that adapts to the current appearance.
            /// Use for tertiary text content with minimal emphasis.
            /// Equivalent to UIColor.tertiaryLabel
            static var tertiaryLabel: Color {
                Color(uiColor: .tertiaryLabel)
            }

            /// The quaternary label color that adapts to the current appearance.
            /// Use for quaternary text content or disabled text.
            /// Equivalent to UIColor.quaternaryLabel
            static var quaternaryLabel: Color {
                Color(uiColor: .quaternaryLabel)
            }

            // MARK: - Interactive Colors

            /// The standard link color that adapts to the current appearance.
            /// Use for clickable links and interactive text.
            /// Equivalent to UIColor.link
            static var link: Color {
                Color(uiColor: .link)
            }

            /// The placeholder text color that adapts to the current appearance.
            /// Use for placeholder text in text fields.
            /// Equivalent to UIColor.placeholderText
            static var placeholderText: Color {
                Color(uiColor: .placeholderText)
            }

            // MARK: - Separator Colors

            /// A separator color that adapts to the current appearance.
            /// Use for thin separator lines that allow content to show through.
            /// Equivalent to UIColor.separator
            static var separator: Color {
                Color(uiColor: .separator)
            }

            /// An opaque separator color that adapts to the current appearance.
            /// Use for separator lines that completely hide content behind them.
            /// Equivalent to UIColor.opaqueSeparator
            static var opaqueSeparator: Color {
                Color(uiColor: .opaqueSeparator)
            }

            // MARK: - Background Colors

            #if os(tvOS)
                /// The primary system background color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemBackground`, so this uses iOS's light (`#FFFFFF`) and dark (`#000000`) values.
                static let systemBackground = adaptive(light: srgb(0xFF, 0xFF, 0xFF, 1), dark: srgb(0x00, 0x00, 0x00, 1))

                /// The secondary system background color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.secondarySystemBackground`, so this uses iOS's light (`#F2F2F7`) and dark (`#1C1C1E`) values.
                static let secondarySystemBackground = adaptive(light: srgb(0xF2, 0xF2, 0xF7, 1), dark: srgb(0x1C, 0x1C, 0x1E, 1))

                /// The tertiary system background color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.tertiarySystemBackground`, so this uses iOS's light (`#FFFFFF`) and dark (`#2C2C2E`) values.
                static let tertiarySystemBackground = adaptive(light: srgb(0xFF, 0xFF, 0xFF, 1), dark: srgb(0x2C, 0x2C, 0x2E, 1))
            #else
                /// The primary system background color that adapts to the current appearance.
                /// Use for the main background of your interface.
                /// Equivalent to UIColor.systemBackground
                static var systemBackground: Color {
                    Color(uiColor: .systemBackground)
                }

                /// The secondary system background color that adapts to the current appearance.
                /// Use for content layered on top of the primary background.
                /// Equivalent to UIColor.secondarySystemBackground
                static var secondarySystemBackground: Color {
                    Color(uiColor: .secondarySystemBackground)
                }

                /// The tertiary system background color that adapts to the current appearance.
                /// Use for content layered on top of secondary backgrounds.
                /// Equivalent to UIColor.tertiarySystemBackground
                static var tertiarySystemBackground: Color {
                    Color(uiColor: .tertiarySystemBackground)
                }
            #endif

            // MARK: - Grouped Background Colors

            #if os(tvOS)
                /// The primary grouped background color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemGroupedBackground`, so this uses iOS's light (`#F2F2F7`) and dark (`#000000`) values.
                static let systemGroupedBackground = adaptive(light: srgb(0xF2, 0xF2, 0xF7, 1), dark: srgb(0x00, 0x00, 0x00, 1))

                /// The secondary grouped background color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.secondarySystemGroupedBackground`, so this uses iOS's light (`#FFFFFF`) and dark (`#1C1C1E`) values.
                static let secondarySystemGroupedBackground = adaptive(light: srgb(0xFF, 0xFF, 0xFF, 1), dark: srgb(0x1C, 0x1C, 0x1E, 1))

                /// The tertiary grouped background color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.tertiarySystemGroupedBackground`, so this uses iOS's light (`#F2F2F7`) and dark (`#2C2C2E`) values.
                static let tertiarySystemGroupedBackground = adaptive(light: srgb(0xF2, 0xF2, 0xF7, 1), dark: srgb(0x2C, 0x2C, 0x2E, 1))
            #else
                /// The primary grouped background color that adapts to the current appearance.
                /// Use for grouped content like table view sections.
                /// Equivalent to UIColor.systemGroupedBackground
                static var systemGroupedBackground: Color {
                    Color(uiColor: .systemGroupedBackground)
                }

                /// The secondary grouped background color that adapts to the current appearance.
                /// Use for grouped content layered on top of the primary grouped background.
                /// Equivalent to UIColor.secondarySystemGroupedBackground
                static var secondarySystemGroupedBackground: Color {
                    Color(uiColor: .secondarySystemGroupedBackground)
                }

                /// The tertiary grouped background color that adapts to the current appearance.
                /// Use for grouped content layered on top of secondary grouped backgrounds.
                /// Equivalent to UIColor.tertiarySystemGroupedBackground
                static var tertiarySystemGroupedBackground: Color {
                    Color(uiColor: .tertiarySystemGroupedBackground)
                }
            #endif

            // MARK: - Fill Colors

            #if os(tvOS)
                /// The primary system fill color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.systemFill`, so this uses iOS's light (`rgb(120, 120, 128)` at 20% opacity)
                /// and dark (`rgb(120, 120, 128)` at 36% opacity) values.
                static let systemFill = adaptive(light: srgb(120, 120, 128, 0.2), dark: srgb(120, 120, 128, 0.36))

                /// The secondary system fill color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.secondarySystemFill`, so this uses iOS's light (`rgb(120, 120, 128)` at 16% opacity)
                /// and dark (`rgb(120, 120, 128)` at 32% opacity) values.
                static let secondarySystemFill = adaptive(light: srgb(120, 120, 128, 0.16), dark: srgb(120, 120, 128, 0.32))

                /// The tertiary system fill color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.tertiarySystemFill`, so this uses iOS's light (`rgb(118, 118, 128)` at 12% opacity)
                /// and dark (`rgb(118, 118, 128)` at 24% opacity) values.
                static let tertiarySystemFill = adaptive(light: srgb(118, 118, 128, 0.12), dark: srgb(118, 118, 128, 0.24))

                /// The quaternary system fill color that adapts to the current appearance.
                ///
                /// tvOS has no `UIColor.quaternarySystemFill`, so this uses iOS's light (`rgb(116, 116, 128)` at 8% opacity)
                /// and dark (`rgb(118, 118, 128)` at 18% opacity) values.
                static let quaternarySystemFill = adaptive(light: srgb(116, 116, 128, 0.08), dark: srgb(118, 118, 128, 0.18))
            #else
                /// The primary system fill color that adapts to the current appearance.
                /// Use for thin and small shapes.
                /// Equivalent to UIColor.systemFill
                static var systemFill: Color {
                    Color(uiColor: .systemFill)
                }

                /// The secondary system fill color that adapts to the current appearance.
                /// Use for medium-size shapes.
                /// Equivalent to UIColor.secondarySystemFill
                static var secondarySystemFill: Color {
                    Color(uiColor: .secondarySystemFill)
                }

                /// The tertiary system fill color that adapts to the current appearance.
                /// Use for large shapes.
                /// Equivalent to UIColor.tertiarySystemFill
                static var tertiarySystemFill: Color {
                    Color(uiColor: .tertiarySystemFill)
                }

                /// The quaternary system fill color that adapts to the current appearance.
                /// Use for large areas containing complex content.
                /// Equivalent to UIColor.quaternarySystemFill
                static var quaternarySystemFill: Color {
                    Color(uiColor: .quaternarySystemFill)
                }
            #endif

            // MARK: - Static Text Colors

            #if os(tvOS)
                /// A light text color for use on dark backgrounds.
                ///
                /// tvOS has no `UIColor.lightText`, so this is opaque white.
                /// It does not adapt to appearance changes.
                static var lightText: Color {
                    .white
                }

                /// A dark text color for use on light backgrounds.
                ///
                /// tvOS has no `UIColor.darkText`, so this matches iOS: opaque black.
                /// It does not adapt to appearance changes; use ``label`` for text that should.
                static var darkText: Color {
                    .black
                }
            #else
                /// A light text color for use on dark backgrounds.
                /// This color does not adapt to appearance changes.
                /// Equivalent to UIColor.lightText
                static var lightText: Color {
                    Color(uiColor: .lightText)
                }

                /// A dark text color for use on light backgrounds.
                /// This color does not adapt to appearance changes.
                /// Equivalent to UIColor.darkText
                static var darkText: Color {
                    Color(uiColor: .darkText)
                }
            #endif

            #if os(tvOS)
                /// Returns a color that uses `dark` under a dark appearance and `light` otherwise.
                private static func adaptive(light: UIColor, dark: UIColor) -> Color {
                    Color(uiColor: UIColor { traits in
                        traits.userInterfaceStyle == .dark ? dark : light
                    })
                }

                /// Returns an sRGB color from 8-bit channel values and an opacity.
                private static func srgb(_ red: Int, _ green: Int, _ blue: Int, _ alpha: CGFloat) -> UIColor {
                    UIColor(red: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: alpha)
                }
            #endif
        }

    #elseif canImport(AppKit)
        import AppKit
        import SwiftUI

        public extension Color {

            // MARK: - Label Colors

            /// The primary label color that adapts to the current appearance.
            static var label: Color {
                Color(nsColor: .labelColor)
            }

            /// The secondary label color that adapts to the current appearance.
            static var secondaryLabel: Color {
                Color(nsColor: .secondaryLabelColor)
            }

            /// The tertiary label color that adapts to the current appearance.
            static var tertiaryLabel: Color {
                Color(nsColor: .tertiaryLabelColor)
            }

            /// The quaternary label color that adapts to the current appearance.
            static var quaternaryLabel: Color {
                Color(nsColor: .quaternaryLabelColor)
            }

            // MARK: - Interactive Colors

            /// The standard link color that adapts to the current appearance.
            static var link: Color {
                Color(nsColor: .linkColor)
            }

            /// The placeholder text color that adapts to the current appearance.
            static var placeholderText: Color {
                Color(nsColor: .placeholderTextColor)
            }

            // MARK: - Separator Colors

            /// A separator color that adapts to the current appearance.
            static var separator: Color {
                Color(nsColor: .separatorColor)
            }

            /// An opaque separator color that adapts to the current appearance.
            ///
            /// AppKit has no opaque separator color, so this uses UIKit's light (`#C6C6C8`) and dark (`#38383A`) values.
            static let opaqueSeparator = adaptive(light: srgb(0xC6, 0xC6, 0xC8), dark: srgb(0x38, 0x38, 0x3A))

            // MARK: - Background Colors

            /// The primary system background color that adapts to the current appearance.
            static var systemBackground: Color {
                Color(nsColor: .windowBackgroundColor)
            }

            /// The secondary system background color that adapts to the current appearance.
            ///
            /// AppKit's background colors can all have the same value, so this uses UIKit's light (`#F2F2F7`) and
            /// elevated dark (`#2C2C2E`) values to stand out from ``systemBackground``.
            static let secondarySystemBackground = adaptive(light: srgb(0xF2, 0xF2, 0xF7), dark: srgb(0x2C, 0x2C, 0x2E))

            /// The tertiary system background color that adapts to the current appearance.
            ///
            /// AppKit's background colors can all have the same value, so this uses the light value of ``systemGray5``
            /// (`#E5E5EA`) and UIKit's elevated dark value (`#3A3A3C`) to stand out from the other levels.
            static let tertiarySystemBackground = adaptive(light: srgb(0xE5, 0xE5, 0xEA), dark: srgb(0x3A, 0x3A, 0x3C))

            // MARK: - Grouped Background Colors

            /// The primary grouped background color that adapts to the current appearance.
            static var systemGroupedBackground: Color {
                Color(nsColor: .windowBackgroundColor)
            }

            /// The secondary grouped background color that adapts to the current appearance.
            ///
            /// On macOS the grouped levels match the plain ones, so this is ``secondarySystemBackground``.
            static var secondarySystemGroupedBackground: Color {
                secondarySystemBackground
            }

            /// The tertiary grouped background color that adapts to the current appearance.
            ///
            /// On macOS the grouped levels match the plain ones, so this is ``tertiarySystemBackground``.
            static var tertiarySystemGroupedBackground: Color {
                tertiarySystemBackground
            }

            // MARK: - Fill Colors

            /// The primary system fill color that adapts to the current appearance.
            /// Use for thin and small shapes.
            /// Equivalent to NSColor.systemFill
            static var systemFill: Color {
                Color(nsColor: .systemFill)
            }

            /// The secondary system fill color that adapts to the current appearance.
            /// Use for medium-size shapes.
            /// Equivalent to NSColor.secondarySystemFill
            static var secondarySystemFill: Color {
                Color(nsColor: .secondarySystemFill)
            }

            /// The tertiary system fill color that adapts to the current appearance.
            /// Use for large shapes.
            /// Equivalent to NSColor.tertiarySystemFill
            static var tertiarySystemFill: Color {
                Color(nsColor: .tertiarySystemFill)
            }

            /// The quaternary system fill color that adapts to the current appearance.
            /// Use for large areas containing complex content.
            /// Equivalent to NSColor.quaternarySystemFill
            static var quaternarySystemFill: Color {
                Color(nsColor: .quaternarySystemFill)
            }

            // MARK: - Static Text Colors

            /// A light text color for use on dark backgrounds.
            /// This color does not adapt to appearance changes.
            /// AppKit has no equivalent, so this matches UIKit's `lightText`: white at 60% opacity.
            static var lightText: Color {
                Color(nsColor: NSColor.white.withAlphaComponent(0.6))
            }

            /// A dark text color for use on light backgrounds.
            /// This color does not adapt to appearance changes.
            /// AppKit has no equivalent, so this matches UIKit's `darkText`: opaque black.
            static var darkText: Color {
                Color(nsColor: .black)
            }

            // MARK: - System Gray Colors

            /// A gray color that adapts to the current appearance.
            static var systemGray: Color {
                Color(nsColor: .systemGray)
            }

            /// A secondary gray color that adapts to the current appearance.
            ///
            /// AppKit has no `systemGray2`, so this uses UIKit's light (`#AEAEB2`) and dark (`#636366`) values.
            static let systemGray2 = adaptive(light: srgb(0xAE, 0xAE, 0xB2), dark: srgb(0x63, 0x63, 0x66))

            /// A tertiary gray color that adapts to the current appearance.
            ///
            /// AppKit has no `systemGray3`, so this uses UIKit's light (`#C7C7CC`) and dark (`#48484A`) values.
            static let systemGray3 = adaptive(light: srgb(0xC7, 0xC7, 0xCC), dark: srgb(0x48, 0x48, 0x4A))

            /// A quaternary gray color that adapts to the current appearance.
            ///
            /// AppKit has no `systemGray4`, so this uses UIKit's light (`#D1D1D6`) and dark (`#3A3A3C`) values.
            static let systemGray4 = adaptive(light: srgb(0xD1, 0xD1, 0xD6), dark: srgb(0x3A, 0x3A, 0x3C))

            /// A quinary gray color that adapts to the current appearance.
            ///
            /// AppKit has no `systemGray5`, so this uses UIKit's light (`#E5E5EA`) and dark (`#2C2C2E`) values.
            static let systemGray5 = adaptive(light: srgb(0xE5, 0xE5, 0xEA), dark: srgb(0x2C, 0x2C, 0x2E))

            /// A senary gray color that adapts to the current appearance.
            ///
            /// AppKit has no `systemGray6`, so this uses UIKit's light (`#F2F2F7`) and dark (`#1C1C1E`) values.
            static let systemGray6 = adaptive(light: srgb(0xF2, 0xF2, 0xF7), dark: srgb(0x1C, 0x1C, 0x1E))

            /// Returns a color that uses `dark` under a dark appearance and `light` otherwise.
            private static func adaptive(light: NSColor, dark: NSColor) -> Color {
                Color(nsColor: NSColor(name: nil) { appearance in
                    appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
                })
            }

            /// Returns an opaque sRGB color from 8-bit channel values.
            private static func srgb(_ red: Int, _ green: Int, _ blue: Int) -> NSColor {
                NSColor(srgbRed: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
            }
        }

    #elseif os(watchOS)
        import SwiftUI

        public extension Color {

            // MARK: - System Gray Colors

            /// A gray color that adapts to the current appearance.
            static var systemGray: Color {
                Color.gray
            }

            /// A secondary gray color that adapts to the current appearance.
            static var systemGray2: Color {
                Color.gray.opacity(0.9)
            }

            /// A tertiary gray color that adapts to the current appearance.
            static var systemGray3: Color {
                Color.gray.opacity(0.8)
            }

            /// A quaternary gray color that adapts to the current appearance.
            static var systemGray4: Color {
                Color.gray.opacity(0.7)
            }

            /// A quinary gray color that adapts to the current appearance.
            static var systemGray5: Color {
                Color.gray.opacity(0.6)
            }

            /// A senary gray color that adapts to the current appearance.
            static var systemGray6: Color {
                Color.gray.opacity(0.5)
            }

            // MARK: - Label Colors

            /// The primary label color that adapts to the current appearance.
            static var label: Color {
                Color.primary
            }

            /// The secondary label color that adapts to the current appearance.
            static var secondaryLabel: Color {
                Color.secondary
            }

            /// The tertiary label color that adapts to the current appearance.
            static var tertiaryLabel: Color {
                Color.secondary.opacity(0.7)
            }

            /// The quaternary label color that adapts to the current appearance.
            static var quaternaryLabel: Color {
                Color.secondary.opacity(0.5)
            }

            // MARK: - Interactive Colors

            /// The standard link color that adapts to the current appearance.
            static var link: Color {
                Color.blue
            }

            /// The placeholder text color that adapts to the current appearance.
            static var placeholderText: Color {
                Color.gray
            }

            // MARK: - Separator Colors

            /// A separator color that adapts to the current appearance.
            static var separator: Color {
                Color.gray.opacity(0.3)
            }

            /// An opaque separator color that adapts to the current appearance.
            static var opaqueSeparator: Color {
                Color.gray
            }

            // MARK: - Background Colors

            /// The primary system background color that adapts to the current appearance.
            static var systemBackground: Color {
                Color.black
            }

            /// The secondary system background color that adapts to the current appearance.
            static var secondarySystemBackground: Color {
                Color(white: 0.1)
            }

            /// The tertiary system background color that adapts to the current appearance.
            static var tertiarySystemBackground: Color {
                Color(white: 0.15)
            }

            // MARK: - Grouped Background Colors

            /// The primary grouped background color that adapts to the current appearance.
            static var systemGroupedBackground: Color {
                Color.black
            }

            /// The secondary grouped background color that adapts to the current appearance.
            static var secondarySystemGroupedBackground: Color {
                Color(white: 0.1)
            }

            /// The tertiary grouped background color that adapts to the current appearance.
            static var tertiarySystemGroupedBackground: Color {
                Color(white: 0.15)
            }

            // MARK: - Fill Colors

            /// The primary system fill color that adapts to the current appearance.
            static var systemFill: Color {
                Color.gray.opacity(0.2)
            }

            /// The secondary system fill color that adapts to the current appearance.
            static var secondarySystemFill: Color {
                Color.gray.opacity(0.15)
            }

            /// The tertiary system fill color that adapts to the current appearance.
            static var tertiarySystemFill: Color {
                Color.gray.opacity(0.1)
            }

            /// The quaternary system fill color that adapts to the current appearance.
            static var quaternarySystemFill: Color {
                Color.gray.opacity(0.05)
            }

            // MARK: - Static Text Colors

            /// A light text color for use on dark backgrounds.
            static var lightText: Color {
                Color.white
            }

            /// A dark text color for use on light backgrounds.
            static var darkText: Color {
                Color.black
            }
        }

    #endif

#endif
