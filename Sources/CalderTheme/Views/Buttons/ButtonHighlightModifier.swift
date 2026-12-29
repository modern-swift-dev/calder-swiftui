#if canImport(SwiftUI)
    import CalderSwiftUI
    import CalderUIKit
    import SwiftUI

    /// Shows which button a person is on, where the system leaves that to custom button styles: the focused button
    /// on tvOS, and the button being looked at on visionOS. It does nothing on the other platforms.
    ///
    /// Apply it inside a button style, around the whole label. `isFocused` is always `false` outside the button.
    struct ButtonHighlightModifier<ButtonShape: Shape>: ViewModifier {
        #if os(tvOS)
            @Environment(\.theme) private var theme
            @Environment(\.isFocused) private var isFocused
        #endif

        /// The shape of the button's background.
        let shape: ButtonShape

        func body(content: Content) -> some View {
            #if os(tvOS)
                // The system's hover effect puts a platter behind text-only buttons even when they aren't focused.
                content.overlay {
                    if isFocused {
                        shape
                            .stroke(theme.text1, lineWidth: 4)
                            .padding(-.xs)
                    }
                }
            #elseif os(visionOS)
                content
                    .contentShape(.hoverEffect, shape)
                    .hoverEffect()
            #else
                content
            #endif
        }
    }
#endif
