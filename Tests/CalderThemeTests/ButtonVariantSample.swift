#if canImport(SwiftUI)
    import CalderTheme
    import SwiftUI

    /// A button for every variant of the themed and bar button styles.
    enum ButtonVariantSample: String, CaseIterable {
        case themedPrimary
        case themedSecondary
        case themedTertiary
        case themedPill
        case themedLink
        case themedRound
        case barTitle
        case barRegular
        case barPrimary
        case barSecondary
        case barDestructive

        static let bar: [ButtonVariantSample] = [.barTitle, .barRegular, .barPrimary, .barSecondary, .barDestructive]

        @MainActor var button: some View {
            button(action: {}, label: { Text(verbatim: "Label") })
        }

        @MainActor @ViewBuilder func button(role: ButtonRole? = nil, action: @escaping @MainActor () -> Void, label: () -> some View) -> some View {
            let button = Button(role: role, action: action, label: label)
            switch self {
                case .themedPrimary:
                    button.applyThemedStyle(variant: .primary())
                case .themedSecondary:
                    button.applyThemedStyle(variant: .secondary())
                case .themedTertiary:
                    button.applyThemedStyle(variant: .tertiary())
                case .themedPill:
                    button.applyThemedStyle(variant: .pill(bg: Color.blue, fg: Color.white))
                case .themedLink:
                    button.applyThemedStyle(variant: .link())
                case .themedRound:
                    button.applyThemedStyle(variant: .round())
                case .barTitle:
                    button.buttonStyle(BarButtonStyle(variant: .title))
                case .barRegular:
                    button.buttonStyle(BarButtonStyle(variant: .regular))
                case .barPrimary:
                    button.buttonStyle(BarButtonStyle(variant: .primary))
                case .barSecondary:
                    button.buttonStyle(BarButtonStyle(variant: .secondary))
                case .barDestructive:
                    button.buttonStyle(BarButtonStyle(variant: .destructive))
            }
        }
    }
#endif
