#if canImport(SwiftUI)
    import CalderSwiftUI
    import Foundation
    import SFSafeSymbols
    import SwiftUI

    public extension ColorScheme {

        /// `.dark` for `.light`, and `.light` for `.dark` or any scheme added later.
        var inverted: ColorScheme {
            switch self {
                case .light:
                    .dark
                case .dark:
                    .light
                @unknown default:
                    .light
            }
        }
    }

    /// A struct representing a themed appearance, encapsulating colors and fonts
    /// based on a given `ThemeDefinition`, `ColorScheme`, and `ColorSchemeContrast`.
    public struct Theme {

        // MARK: - Properties

        /// The theme definition that contains color and font specifications.
        public let definition: ThemeDefinition

        /// The current color scheme, either light or dark.
        public let scheme: ColorScheme

        /// The current contrast setting, standard or increased.
        public let contrast: ColorSchemeContrast

        /// The dynamic content size for the font
        private let dynamicTypeSize: DynamicTypeSize

        /// The environment that adaptive colors are resolved in, with this theme's color scheme, or `nil` to let them
        /// follow the view that uses them.
        private let resolutionEnvironment: EnvironmentValues?

        // MARK: - Initializer

        /// Initializes a `Theme` instance with a given theme definition, color scheme, and contrast setting.
        /// - Parameters:
        ///   - definition: The `ThemeDefinition` containing color and font styles.
        ///   - scheme: The color scheme, typically `.light` or `.dark`.
        ///   - contrast: The contrast setting, supporting accessibility needs.
        ///   - dynamicTypeSize: The dynamic type size used to scale fonts.
        public init(definition: ThemeDefinition, scheme: ColorScheme, contrast: ColorSchemeContrast, dynamicTypeSize: DynamicTypeSize) {
            self.definition = definition
            self.scheme = scheme
            self.contrast = contrast
            self.dynamicTypeSize = dynamicTypeSize
            resolutionEnvironment = nil
        }

        /// Creates the theme of `environment` for `scheme`, whose colors don't follow the view that uses them.
        fileprivate init(environment: EnvironmentValues, fixedScheme scheme: ColorScheme) {
            definition = environment.themeDefinition
            self.scheme = scheme
            contrast = environment.colorSchemeContrast
            dynamicTypeSize = environment.dynamicTypeSize
            var environment = environment
            environment.colorScheme = scheme
            resolutionEnvironment = environment
        }

        // MARK: - Colors

        private func color(_ themeColor: ThemeColor) -> Color {
            let color = themeColor.getColor(scheme: scheme, contrast: contrast)
            guard let environment = resolutionEnvironment else {
                return color
            }
            var invertedEnvironment = environment
            invertedEnvironment.colorScheme = scheme.inverted
            let resolved = color.resolve(in: environment)
            // A color that is the same in both schemes doesn't need fixing, so it stays the one of the definition.
            return resolved == color.resolve(in: invertedEnvironment) ? color : Color(resolved)
        }

        /// The accent color, from ``ThemeDefinition/primary``.
        public var primary: Color {
            color(definition.primary)
        }

        /// The color of text and symbols drawn over ``primary``.
        public var textOverPrimary: Color {
            color(definition.textOverPrimary)
        }

        /// The second accent color, from ``ThemeDefinition/secondary``.
        public var secondary: Color {
            color(definition.secondary)
        }

        /// The color of text and symbols drawn over ``secondary``.
        public var textOverSecondary: Color {
            color(definition.textOverSecondary)
        }

        /// The base background color, from ``ThemeDefinition/background1``.
        public var background1: Color {
            color(definition.background1)
        }

        /// The second-level background color, from ``ThemeDefinition/background2``.
        public var background2: Color {
            color(definition.background2)
        }

        /// The third-level background color, from ``ThemeDefinition/background3``.
        public var background3: Color {
            color(definition.background3)
        }

        /// The color of high-emphasis text, from ``ThemeDefinition/text1``.
        public var text1: Color {
            color(definition.text1)
        }

        /// The color of secondary text, from ``ThemeDefinition/text2``.
        public var text2: Color {
            color(definition.text2)
        }

        /// The color of low-emphasis text and input borders, from ``ThemeDefinition/text3``.
        public var text3: Color {
            color(definition.text3)
        }

        /// The text field background color, from ``ThemeDefinition/textField``.
        public var textField: Color {
            color(definition.textField)
        }

        /// The color for text being edited, from ``ThemeDefinition/textFieldEdit``.
        public var textFieldEdit: Color {
            color(definition.textFieldEdit)
        }

        /// The placeholder text color, from ``ThemeDefinition/textFieldPlaceholder``.
        public var textFieldPlaceholder: Color {
            color(definition.textFieldPlaceholder)
        }

        /// The success status color, from ``ThemeDefinition/success``.
        public var success: Color {
            color(definition.success)
        }

        /// The color of text and symbols drawn over ``success``.
        public var textOverSuccess: Color {
            color(definition.textOverSuccess)
        }

        /// The in-progress status color, from ``ThemeDefinition/inProgress``.
        public var inProgress: Color {
            color(definition.inProgress)
        }

        /// The color of text and symbols drawn over ``inProgress``.
        public var textOverInProgress: Color {
            color(definition.textOverInProgress)
        }

        /// The warning status color, from ``ThemeDefinition/warning``.
        public var warning: Color {
            color(definition.warning)
        }

        /// The color of text and symbols drawn over ``warning``.
        public var textOverWarning: Color {
            color(definition.textOverWarning)
        }

        /// The error and destructive-action color, from ``ThemeDefinition/error``.
        public var error: Color {
            color(definition.error)
        }

        /// The color of text and symbols drawn over ``error``.
        public var textOverError: Color {
            color(definition.textOverError)
        }

        /// The informational status color, from ``ThemeDefinition/info``.
        public var info: Color {
            color(definition.info)
        }

        /// The color of text and symbols drawn over ``info``.
        public var textOverInfo: Color {
            color(definition.textOverInfo)
        }

        /// The color for inactive elements, from ``ThemeDefinition/inactive``.
        public var inactive: Color {
            color(definition.inactive)
        }

        /// The color of text and symbols drawn over ``inactive``.
        public var textOverInactive: Color {
            color(definition.textOverInactive)
        }

        /// `Color.clear`, whatever the theme definition.
        public var transparent: Color {
            .clear
        }

        /// A screen background: a diagonal gradient, from top leading to bottom trailing, between two tints of
        /// ``primary``. In light mode both are lightened, by 0.65 and 0.9. In dark mode both are darkened by the
        /// same amounts.
        public var backgroundGradient: LinearGradient {
            if scheme == .light {
                .init(colors: [
                    self.primary.lighten(amount: 0.65),
                    self.primary.lighten(amount: 0.9)
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
            } else {
                .init(colors: [
                    self.primary.darken(amount: 0.65),
                    self.primary.darken(amount: 0.9)
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }

        /// A diagonal gradient from ``primary`` at the top leading corner to ``secondary`` at the bottom trailing one.
        public var titleGradient: LinearGradient {
            .init(colors: [
                self.primary,
                self.secondary
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
        }

        /// The border color for the current scheme and contrast.
        public var border: Color {
            color(definition.border)
        }

        /// The shadow color for the current scheme and contrast.
        public var shadow: Color {
            color(definition.shadow)
        }
    }

    // MARK: - Environment Integration

    /// Environment key for defining a custom theme definition.
    private struct ThemeDefinitionEnv: EnvironmentKey {
        /// The value type stored in the environment.
        typealias Value = ThemeDefinition

        /// The default value for the theme definition.
        static var defaultValue: ThemeDefinition {
            .init()
        }
    }

    /// Extends `EnvironmentValues` to include `ThemeDefinition` and `Theme` as environment properties.
    public extension EnvironmentValues {

        /// The current `ThemeDefinition` stored in the environment.
        var themeDefinition: ThemeDefinition {
            get { self[ThemeDefinitionEnv.self] }
            set { self[ThemeDefinitionEnv.self] = newValue }
        }

        /// The computed `Theme` object, based on the `themeDefinition`, current color scheme, and contrast settings.
        var theme: Theme {
            .init(definition: themeDefinition, scheme: colorScheme, contrast: colorSchemeContrast, dynamicTypeSize: dynamicTypeSize)
        }

        /// The computed `Theme` object, based on the `themeDefinition`, dark color scheme, and current contrast setting.
        ///
        /// Its colors keep their dark value in a view with a light color scheme, also those that adapt to the
        /// color scheme, such as the default ``Theme/background1`` and ``Theme/text1``.
        var darkTheme: Theme {
            .init(environment: self, fixedScheme: .dark)
        }

        /// The computed `Theme` object, based on the `themeDefinition`, light color scheme, and current contrast setting.
        ///
        /// Its colors keep their light value in a view with a dark color scheme, also those that adapt to the
        /// color scheme, such as the default ``Theme/background1`` and ``Theme/text1``.
        var lightTheme: Theme {
            .init(environment: self, fixedScheme: .light)
        }
    }

#endif
