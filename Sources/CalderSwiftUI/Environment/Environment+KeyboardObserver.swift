#if canImport(SwiftUI) && canImport(UIKit) && !os(watchOS) && !os(tvOS)
    import Combine
    import Foundation
    import GameController
    import SwiftUI

    /// Observes the software keyboard and hardware keyboards, and publishes their state on the main actor.
    ///
    /// `KeyboardObserver` uses the Observation framework, so SwiftUI views that read its properties, including
    /// views that obtain it through `@Environment(\.keyboardObserver)`, update when keyboard state changes.
    /// It also conforms to `ObservableObject` for source compatibility with `@StateObject` and `@ObservedObject`
    /// call sites; prefer `@State` or `@Environment` in new code.
    ///
    /// UIKit doesn't tell whether the keyboard is on screen, only when it changes. An observer created while the
    /// keyboard is up, including the shared one at its first use, reports it as hidden until the keyboard is shown
    /// again or its frame changes. To avoid that, create the observer before the user can start editing.
    ///
    /// Observation continues for the lifetime of this object. Notifications are applied on the main actor in the order they are posted.
    @MainActor @Observable public class KeyboardObserver: ObservableObject {

        /// Whether a local keyboard is on screen.
        ///
        /// It becomes `true` when the keyboard is shown, or when its frame changes to one on the screen, and `false`
        /// when it's hidden, or when its frame changes to one off the screen. On visionOS, which has no screen to
        /// compare the frame with, only showing and hiding the keyboard change it.
        public private(set) var visible: Bool = false
        /// Whether a hardware keyboard is connected, whether or not the software keyboard is visible.
        ///
        /// The value comes from `GCKeyboard` in the Game Controller framework. The system can take a moment to report
        /// a keyboard that was connected before the app first asked for one, so it can be `false` at first.
        public private(set) var isHardwareKeyboard: Bool

        /// The size reported by the most recent local keyboard frame notification while visible, or zero while hidden.
        ///
        /// Frame changes from non-local keyboards, and those that leave a hidden keyboard off screen, are ignored.
        public private(set) var keyboardSize: CGSize = .zero
        private let events: AsyncStream<KeyboardEvent>.Continuation
        private let subscription: AnyCancellable

        /// Starts observing keyboards. Create and access the observer on the main actor.
        ///
        /// Keyboard show, frame-change, and hide notifications from the local keyboard are applied on the main
        /// actor one at a time, in the order they are posted. Notifications from other keyboards are ignored.
        public init() {
            let (stream, continuation) = AsyncStream.makeStream(of: KeyboardEvent.self)
            events = continuation
            isHardwareKeyboard = GCKeyboard.coalesced != nil
            let center = NotificationCenter.default
            subscription = Publishers.Merge5(
                center.publisher(for: UIResponder.keyboardDidShowNotification),
                center.publisher(for: UIResponder.keyboardDidChangeFrameNotification),
                center.publisher(for: UIResponder.keyboardDidHideNotification),
                center.publisher(for: .GCKeyboardDidConnect),
                center.publisher(for: .GCKeyboardDidDisconnect)
            )
            .compactMap { @Sendable notification in KeyboardEvent(notification) }
            .sink { @Sendable event in continuation.yield(event) }

            Task { @MainActor [weak self] in
                for await event in stream {
                    self?.apply(event)
                }
            }
        }

        deinit {
            events.finish()
        }

        private func apply(_ event: KeyboardEvent) {
            switch event {
                case let .frameChange(frame, screen) where !visible && !isOnScreen(frame, of: screen):
                    return
                case let .hardwareKeyboard(connected) where connected == isHardwareKeyboard:
                    return
                default:
                    objectWillChange.send()
            }
            switch event {
                case let .show(size):
                    visible = true
                    if let size {
                        keyboardSize = size
                    }
                case let .frameChange(frame, screen):
                    // Without a screen to compare the frame with, a visible keyboard stays visible.
                    visible = screen == nil || isOnScreen(frame, of: screen)
                    keyboardSize = visible ? frame.size : .zero
                case .hide:
                    visible = false
                    keyboardSize = .zero
                case let .hardwareKeyboard(connected):
                    isHardwareKeyboard = connected
            }
        }

        /// Whether a keyboard frame shows on its screen. A hidden keyboard is below the screen or has no height.
        private func isOnScreen(_ frame: CGRect, of screen: KeyboardScreen?) -> Bool {
            #if os(visionOS)
                false
            #else
                screen.map { frame.height > 0 && frame.intersects($0.bounds) } ?? false
            #endif
        }

        #if os(visionOS)
            /// visionOS has no screens.
            private typealias KeyboardScreen = Never
        #else
            private typealias KeyboardScreen = UIScreen
        #endif

        /// A keyboard notification reduced to the values the observer applies.
        private enum KeyboardEvent: Sendable {
            case show(size: CGSize?)
            case frameChange(frame: CGRect, screen: KeyboardScreen?)
            case hide
            case hardwareKeyboard(connected: Bool)

            init?(_ notification: Notification) {
                let userInfo = notification.userInfo
                let isLocal = (userInfo?[UIResponder.keyboardIsLocalUserInfoKey] as? NSNumber)?.boolValue ?? false
                let frame = (userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
                switch notification.name {
                    case UIResponder.keyboardDidShowNotification:
                        guard isLocal else {
                            return nil
                        }
                        self = .show(size: frame?.size)
                    case UIResponder.keyboardDidChangeFrameNotification:
                        guard isLocal, let frame else {
                            return nil
                        }
                        self = .frameChange(frame: frame, screen: notification.object as? KeyboardScreen)
                    case UIResponder.keyboardDidHideNotification:
                        guard isLocal else {
                            return nil
                        }
                        self = .hide
                    case .GCKeyboardDidConnect:
                        self = .hardwareKeyboard(connected: true)
                    case .GCKeyboardDidDisconnect:
                        self = .hardwareKeyboard(connected: false)
                    default:
                        return nil
                }
            }
        }
    }

    /// Stores an optional override and retains the shared main-actor fallback observer.
    private struct KeyboardObserverEnv: EnvironmentKey {
        static let defaultValue: KeyboardObserver? = nil
        @MainActor static let sharedObserver = KeyboardObserver()
    }

    @MainActor
    public extension EnvironmentValues {
        /// The main-actor keyboard observer, using a shared observer when no override is supplied.
        var keyboardObserver: KeyboardObserver {
            get { self[KeyboardObserverEnv.self] ?? KeyboardObserverEnv.sharedObserver }
            set { self[KeyboardObserverEnv.self] = newValue }
        }
    }
#endif
