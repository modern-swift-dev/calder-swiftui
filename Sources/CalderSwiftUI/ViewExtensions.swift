#if canImport(SwiftUI)
    import Foundation
    #if canImport(SwiftUI)
        import SwiftUI

        public extension View {

            /// Erase any view to it's any view counterpart
            func eraseToAnyView() -> AnyView {
                AnyView(self)
            }

            /// Applies a transformation to this view inline, which is useful for conditional modifiers such as
            /// availability checks that a plain modifier chain can't express.
            /// - Parameter modifier: A closure that receives this view and returns the transformed view.
            /// - Returns: The view that `modifier` returns.
            func modify(@ViewBuilder _ modifier: (Self) -> some View) -> some View {
                modifier(self)
            }
        }

        public extension ToolbarContent {

            /// Applies a transformation to this toolbar content inline, which is useful for conditional modifiers such as
            /// availability checks that a plain modifier chain can't express.
            ///
            /// - Important: Don't put an `#available` check in `modifier`. With the iOS and macOS 27.2 SDKs, it makes
            ///   optimized builds fail to link because SwiftUI doesn't export
            ///   `ToolbarContentBuilder.buildLimitedAvailability(_:)`. Check availability in a regular function that
            ///   returns `some ToolbarContent` instead.
            /// - Parameter modifier: A closure that receives this toolbar content and returns the transformed content.
            /// - Returns: The toolbar content that `modifier` returns.
            func modify(@ToolbarContentBuilder _ modifier: (Self) -> some ToolbarContent) -> some ToolbarContent {
                modifier(self)
            }

            /// Hides the shared glass background that the system draws behind toolbar items.
            ///
            /// The background is hidden only on iOS 26, macOS 26, and later. On earlier versions, and on
            /// tvOS, watchOS, and visionOS, the content is returned unchanged.
            ///
            /// - Parameter disable: Whether to hide the shared background. Defaults to `true`.
            /// - Returns: The toolbar content, with the shared background hidden when `disable` is `true`.
            func disableSharedBackground(_ disable: Bool = true) -> some ToolbarContent {
                // The availability check stays outside `@ToolbarContentBuilder`: an `#available` branch in a builder
                // calls `buildLimitedAvailability`, which the iOS and macOS 27.2 SDKs don't export, so optimized
                // builds fail to link.
                #if !os(tvOS) && !os(watchOS) && !os(visionOS)
                    if #available(iOS 26, macOS 26, *) {
                        return sharedBackground(hidden: disable)
                    } else {
                        return self
                    }
                #else
                    return self
                #endif
            }

            #if !os(tvOS) && !os(watchOS) && !os(visionOS)
                @available(iOS 26, macOS 26, *)
                @ToolbarContentBuilder private func sharedBackground(hidden: Bool) -> some ToolbarContent {
                    if hidden {
                        sharedBackgroundVisibility(.hidden)
                    } else {
                        self
                    }
                }
            #endif

            /// The previous, misspelled name of ``disableSharedBackground(_:)``.
            @available(*, deprecated, renamed: "disableSharedBackground(_:)")
            func disableSharedbackground(disable: Bool) -> some ToolbarContent {
                disableSharedBackground(disable)
            }
        }

    #endif

#endif
