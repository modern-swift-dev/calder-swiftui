#if canImport(SwiftUI)
    #if !os(watchOS) && !os(tvOS)
        import SwiftUI
        #if os(macOS)
            import AppKit
        #else
            import UIKit
        #endif

        /// Reports whether a focused text editor contains text that is being composed, such as pinyin that isn't
        /// converted to Chinese characters yet.
        ///
        /// SwiftUI doesn't expose the composed text, so the modifier reads it from the native text view when the
        /// view posts that it changed. Only the focused text view is edited.
        struct TextCompositionModifier: ViewModifier {
            /// Whether the text editor has focus.
            let isFocused: Bool
            /// Whether text is being composed in the text editor.
            @Binding var isComposing: Bool

            func body(content: Content) -> some View {
                content
                    .onReceive(NotificationCenter.default.publisher(for: Self.textDidChange)) { notification in
                        if isFocused {
                            isComposing = Self.hasMarkedText(notification.object)
                        }
                    }
                #if os(macOS)
                    // AppKit posts no text change while text is being composed, but the selection changes with it.
                    // It also changes in the middle of committing the text, so only the text change ends the composition.
                    .onReceive(NotificationCenter.default.publisher(for: NSTextView.didChangeSelectionNotification)) { notification in
                        if isFocused, Self.hasMarkedText(notification.object) {
                            isComposing = true
                        }
                    }
                #endif
                    .onChange(of: isFocused) {
                        if !isFocused {
                            isComposing = false
                        }
                    }
            }

            #if os(macOS)
                private static let textDidChange = NSText.didChangeNotification

                private static func hasMarkedText(_ textView: Any?) -> Bool {
                    (textView as? NSTextView)?.hasMarkedText() ?? false
                }
            #else
                private static let textDidChange = UITextView.textDidChangeNotification

                private static func hasMarkedText(_ textView: Any?) -> Bool {
                    (textView as? UITextView)?.markedTextRange != nil
                }
            #endif
        }
    #endif
#endif
