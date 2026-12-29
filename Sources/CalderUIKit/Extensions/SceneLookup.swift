#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)
        import UIKit

        /// The rules `UIApplication` uses to pick scenes and windows out of all connected scenes.
        ///
        /// Every scene in the requested activation state is considered. The scene with the active appearance, which is the
        /// one the user is working in, comes first. Among the others, those that hold a key window come first: every
        /// scene can have one, so a key window alone doesn't tell which scene is in use.
        @MainActor enum SceneLookup {

            static func scenes<Scene: SceneWindowing>(in scenes: [Scene], for state: UIScene.ActivationState) -> [Scene] {
                let matching = scenes.filter { $0.activationState == state }
                let ranked = matching.filter { $0.keyWindow != nil } + matching.filter { $0.keyWindow == nil }
                return ranked.filter { $0.activeAppearance == .active } + ranked.filter { $0.activeAppearance != .active }
            }

            /// The scene to read state such as the interface orientation from: the first foreground-active scene, then a visible
            /// inactive one, otherwise any scene.
            static func foregroundActiveOrAny<Scene: SceneWindowing>(in scenes: [Scene]) -> Scene? {
                self.scenes(in: scenes, for: .foregroundActive).first
                    ?? self.scenes(in: scenes, for: .foregroundInactive).first
                    ?? scenes.first
            }

            static func keyWindow(in scenes: [some SceneWindowing], for state: UIScene.ActivationState) -> UIWindow? {
                self.scenes(in: scenes, for: state).lazy.compactMap(\.keyWindow).first
            }

            static func window(in scenes: [some SceneWindowing], for state: UIScene.ActivationState) -> UIWindow? {
                keyWindow(in: scenes, for: state) ?? self.scenes(in: scenes, for: state).lazy.compactMap(\.windows.last).first
            }

            static func windows(in scenes: [some SceneWindowing], for state: UIScene.ActivationState) -> [UIWindow] {
                self.scenes(in: scenes, for: state).flatMap(\.windows)
            }

            static func keyWindows(in scenes: [some SceneWindowing], for state: UIScene.ActivationState) -> [UIWindow] {
                windows(in: scenes, for: state).filter(\.isKeyWindow)
            }
        }
    #endif

#endif
