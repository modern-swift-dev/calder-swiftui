#if canImport(SwiftUI)
    import CalderSwiftUI
    import SwiftUI
    #if canImport(UIKit)
        import UIKit
    #endif

    /// A theme definition that defines various colors and fonts used throughout the UI.
    public struct ThemeDefinition {

        /// Creates a theme definition with Calder's default colors.
        ///
        /// Each `textOver` color has a contrast ratio of at least 4.5 with its background color, and at least 7 in
        /// the light appearance with increased contrast.
        public init() {}

        // MARK: - Primary Colors
        /// The accent color of themed buttons, toggles, focused inputs, selection indicators, progress views such as
        /// ``PercentBar``, and the info variants of ``MessageBox``, ``StatusPill``, and ``Tile``. Defaults to a blue based on `#066CDB`.
        ///
        /// In dark mode, themed buttons without a fill lighten it for their text if it's hard to read on ``background3``.
        public var primary: ThemeColor = .init(lighten: "#066CDB", ratio: 0.05, lightContrastRatio: 0.2)
        /// Text over ``primary``, such as the labels of primary buttons, destructive ones included. Defaults to white.
        public var textOverPrimary: ThemeColor = .init(light: .white, dark: .white)
        /// A second accent for your own views and the end color of ``Theme/titleGradient``. Calder's secondary
        /// button styles use ``primary``, not this color. Defaults to a violet based on `#615AE4`.
        public var secondary: ThemeColor = .init(lighten: "#615AE4", ratio: 0.05, lightContrastRatio: 0.2)
        /// Text over ``secondary``. Calder's components don't read it. Defaults to white.
        public var textOverSecondary: ThemeColor = .init(light: .white, dark: .white)

        // MARK: - Background & Surface Colors

        /// The background of a ``ListRow`` created with view builders and of the barcode scanner's unavailable
        /// screen. Defaults to the system background.
        public var background1: ThemeColor = .init(
            light: .systemBackground,
            dark: .systemBackground
        )

        /// A second-level background for your own views. Calder's components don't read it. Defaults to the
        /// secondary system background.
        public var background2: ThemeColor = .init(
            light: .secondarySystemBackground,
            dark: .secondarySystemBackground
        )

        /// The fill of ``SegmentedControl`` and ``PercentageCircle`` tracks, ``FramedIcon`` frames, chart gridlines,
        /// and some toggle backgrounds. In dark mode, the text of themed buttons without a fill is made legible on it.
        /// Defaults to the tertiary system background.
        public var background3: ThemeColor = .init(
            light: .tertiarySystemBackground,
            dark: .tertiarySystemBackground
        )

        // MARK: - Borders
        /// The outline of cards, drawn by ``Cardify`` and card-style ``ListRow``. Defaults to the quaternary label color.
        public var border: ThemeColor = .init(
            light: .quaternaryLabel,
            dark: .quaternaryLabel
        )

        /// The shadow of cards, message boxes, and themed buttons. Defaults to the tertiary label color in light
        /// mode and no shadow in dark mode.
        public var shadow: ThemeColor = .init(
            light: .tertiaryLabel,
            dark: .clear
        )

        // MARK: - Text Colors

        /// Primary text color, typically used for high-emphasis text.
        public var text1: ThemeColor = .init(
            light: .label,
            dark: .label
        )
        /// Secondary text, such as subtitles. Defaults to the secondary label color.
        public var text2: ThemeColor = .init(
            light: .secondaryLabel,
            dark: .secondaryLabel
        )
        /// Low-emphasis text, such as captions, and the borders of inputs and off toggles. Defaults to the tertiary label color.
        public var text3: ThemeColor = .init(
            light: .tertiaryLabel,
            dark: .tertiaryLabel
        )

        /// A text field background for your own views. Calder's components don't read it. Defaults to the tertiary
        /// system background.
        public var textField: ThemeColor = .init(
            light: .tertiarySystemBackground,
            dark: .tertiarySystemBackground
        )
        /// A color for text being edited. Calder's components don't read it. Defaults to `Color.primary`.
        public var textFieldEdit: ThemeColor = .init(
            light: .primary,
            dark: .primary
        )
        /// The placeholder of ``TextView`` and ``AttributedTextView``. Defaults to the placeholder text color.
        public var textFieldPlaceholder: ThemeColor = .init(
            light: .placeholderText,
            dark: .placeholderText
        )

        /// The success variants of ``MessageBox`` and ``StatusPill``. Defaults to a green based on `#2E7534`.
        public var success: ThemeColor = .init(lighten: "#2E7534", ratio: 0.1, lightContrastRatio: 0.2)
        /// Text over ``success``. Defaults to white.
        public var textOverSuccess: ThemeColor = .init(light: .white, dark: .white)
        /// A color for work in progress, for your own views. Calder's components don't read it. Defaults to an
        /// orange based on `#F2994A`.
        public var inProgress: ThemeColor = .init(lighten: "#F2994A", ratio: 0.1)
        /// Text over ``inProgress``. Calder's components don't read it. Defaults to black.
        public var textOverInProgress: ThemeColor = .init(light: .black, dark: .black)
        /// The warning variants of ``MessageBox``, ``StatusPill``, and ``Tile``, and the empty state of
        /// ``GenericStateView``. Defaults to a yellow based on `#F2C94C`.
        public var warning: ThemeColor = .init(lighten: "#F2C94C", ratio: 0.1)
        /// Text over ``warning``. Defaults to black.
        public var textOverWarning: ThemeColor = .init(light: .black, dark: .black)
        /// Destructive actions, invalid inputs, required-field asterisks, and error states. Defaults to a red
        /// based on `#C62F2F`.
        ///
        /// In dark mode, themed buttons without a fill lighten it for their text if it's hard to read on ``background3``.
        public var error: ThemeColor = .init(lighten: "#C62F2F", ratio: 0.1, lightContrastRatio: 0.2)
        /// Text over ``error``. Defaults to white.
        public var textOverError: ThemeColor = .init(light: .white, dark: .white)
        /// An informational color for your own views. Calder's info variants use ``primary``, so changing this
        /// color doesn't restyle them. Defaults to the same blue as ``primary``.
        public var info: ThemeColor = .init(lighten: "#066CDB", ratio: 0.05, lightContrastRatio: 0.2)
        /// Text over ``info``. Calder's components don't read it. Defaults to white.
        public var textOverInfo: ThemeColor = .init(light: .white, dark: .white)
        /// A color for inactive elements. Calder's components don't read it. Defaults to the system grouped background.
        public var inactive: ThemeColor = .init(light: .systemGroupedBackground, dark: .systemGroupedBackground)
        /// Text over ``inactive``. Calder's components don't read it. Defaults to the secondary label color.
        public var textOverInactive: ThemeColor = .init(light: .secondaryLabel, dark: .secondaryLabel)

    }

#endif
