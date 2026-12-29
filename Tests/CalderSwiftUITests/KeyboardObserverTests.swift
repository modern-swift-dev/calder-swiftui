#if canImport(SwiftUI) && canImport(UIKit) && !os(watchOS) && !os(tvOS)
    import CalderSwiftUI
    import Combine
    import Foundation
    import GameController
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct KeyboardObserverTests {
        @Test func `keyboard notifications update main actor state`() async throws {
            let observer = KeyboardObserver()
            let softwareSize = CGSize(width: 320, height: 300)
            NotificationCenter.default.post(
                name: UIResponder.keyboardDidShowNotification,
                object: nil,
                userInfo: [
                    UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: true),
                    UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: CGRect(origin: .zero, size: softwareSize))
                ]
            )
            try await waitUntil { observer.visible && observer.keyboardSize == softwareSize }

            let hardwareSize = CGSize(width: 320, height: 55)
            NotificationCenter.default.post(
                name: UIResponder.keyboardDidChangeFrameNotification,
                object: nil,
                userInfo: [
                    UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: true),
                    UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: CGRect(origin: .zero, size: hardwareSize))
                ]
            )
            try await waitUntil { observer.keyboardSize == hardwareSize }

            postHide()
            try await waitUntil { !observer.visible }
            #expect(observer.keyboardSize == .zero)
        }

        @Test func `hide notifications from a non-local keyboard are ignored`() async throws {
            let observer = KeyboardObserver()
            let localSize = CGSize(width: 320, height: 300)
            postShow(size: localSize)
            try await waitUntil { observer.visible && observer.keyboardSize == localSize }

            postHide(isLocal: false)
            // A later local frame change is the first change applied when the remote hide is ignored.
            let newSize = CGSize(width: 320, height: 280)
            postFrameChange(size: newSize)
            try await waitUntil { observer.keyboardSize == newSize }
            #expect(observer.visible)
        }

        @Test func `show frame change and hide notifications apply in arrival order`() async throws {
            let observer = KeyboardObserver()
            postShow(size: CGSize(width: 320, height: 300))
            postFrameChange(size: CGSize(width: 320, height: 280))
            postHide()
            postShow(size: CGSize(width: 320, height: 260))
            postFrameChange(size: CGSize(width: 320, height: 55))
            try await waitUntil { observer.visible && observer.keyboardSize == CGSize(width: 320, height: 55) }

            postFrameChange(size: CGSize(width: 320, height: 300))
            postHide()
            try await waitUntil { !observer.visible }
            #expect(observer.keyboardSize == .zero)
        }

        @Test func `frame changes from a non-local keyboard are ignored`() async throws {
            let observer = KeyboardObserver()
            let localSize = CGSize(width: 320, height: 300)
            postShow(size: localSize)
            try await waitUntil { observer.visible && observer.keyboardSize == localSize }

            var changeCount = 0
            let subscription = observer.objectWillChange.sink { changeCount += 1 }
            postFrameChange(size: CGSize(width: 320, height: 55), isLocal: false)
            // A later local show without a frame is the first change applied when the remote frame change is ignored.
            postShow(size: nil)
            try await waitUntil { changeCount > 0 }
            #expect(observer.keyboardSize == localSize)
            subscription.cancel()
        }

        @Test func `size stays zero while the keyboard is hidden`() async throws {
            let observer = KeyboardObserver()
            var changeCount = 0
            let subscription = observer.objectWillChange.sink { changeCount += 1 }
            postFrameChange(size: CGSize(width: 320, height: 300))
            postShow(size: CGSize(width: 320, height: 280))
            postHide()
            postFrameChange(size: CGSize(width: 320, height: 55))
            // A later local show without a frame proves the hidden frame change was processed first.
            postShow(size: nil)
            // Events apply one at a time, so wait for all three applied changes (show, hide, show) rather than
            // `visible`, which is already true between the first show and the hide.
            try await waitUntil { changeCount >= 3 }
            #expect(observer.visible)
            #expect(observer.keyboardSize == .zero)
            subscription.cancel()
        }

        #if !os(visionOS)
            @Test func `a frame change of a keyboard already on screen counts as shown`() async throws {
                let observer = KeyboardObserver()
                let screen = UIWindow().screen
                let size = CGSize(width: screen.bounds.width, height: 300)

                postFrameChange(CGRect(origin: CGPoint(x: 0, y: screen.bounds.maxY - 300), size: size), on: screen)

                try await waitUntil { observer.visible }
                #expect(observer.keyboardSize == size)
            }

            @Test func `frame changes of hidden and remote keyboards don't count as shown`() async throws {
                let observer = KeyboardObserver()
                let screen = UIWindow().screen
                let width = screen.bounds.width
                var changeCount = 0
                let subscription = observer.objectWillChange.sink { changeCount += 1 }

                // Below the screen, without a height as with a hardware keyboard on iPhone, and of another app.
                postFrameChange(CGRect(x: 0, y: screen.bounds.maxY, width: width, height: 300), on: screen)
                postFrameChange(CGRect(x: 0, y: screen.bounds.maxY, width: width, height: 0), on: screen)
                postFrameChange(CGRect(x: 0, y: screen.bounds.maxY - 300, width: width, height: 300), on: screen, isLocal: false)
                // Events apply in order, so once this show is applied, the others were ignored.
                postShow(size: nil)
                try await waitUntil { observer.visible }

                #expect(changeCount == 1)
                #expect(observer.keyboardSize == .zero)
                subscription.cancel()
            }

            @Test func `a frame change that moves the keyboard off screen counts as hidden`() async throws {
                let observer = KeyboardObserver()
                let screen = UIWindow().screen
                let size = CGSize(width: screen.bounds.width, height: 300)
                postFrameChange(CGRect(origin: CGPoint(x: 0, y: screen.bounds.maxY - 300), size: size), on: screen)
                try await waitUntil { observer.visible }

                postFrameChange(CGRect(origin: CGPoint(x: 0, y: screen.bounds.maxY), size: size), on: screen)

                try await waitUntil { !observer.visible }
                #expect(observer.keyboardSize == .zero)
            }

            private func postFrameChange(_ frame: CGRect, on screen: UIScreen, isLocal: Bool = true) {
                NotificationCenter.default.post(
                    name: UIResponder.keyboardDidChangeFrameNotification,
                    object: screen,
                    userInfo: [
                        UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: isLocal),
                        UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: frame)
                    ]
                )
            }
        #endif

        @Test func `hardware keyboard follows its connection whether or not the software keyboard is visible`() async throws {
            let observer = KeyboardObserver()
            NotificationCenter.default.post(name: .GCKeyboardDidConnect, object: nil)
            try await waitUntil { observer.isHardwareKeyboard }
            #expect(!observer.visible)

            postShow(size: CGSize(width: 320, height: 300))
            try await waitUntil { observer.visible }
            #expect(observer.isHardwareKeyboard)
            postHide()
            try await waitUntil { !observer.visible }
            #expect(observer.isHardwareKeyboard)

            NotificationCenter.default.post(name: .GCKeyboardDidDisconnect, object: nil)
            try await waitUntil { !observer.isHardwareKeyboard }

            // The height of the software keyboard says nothing about a hardware keyboard.
            postShow(size: CGSize(width: 320, height: 55))
            try await waitUntil { observer.visible }
            #expect(!observer.isHardwareKeyboard)
        }

        @Test func `notification subscriptions do not retain observer`() {
            var observer: KeyboardObserver? = KeyboardObserver()
            weak let weakObserver = observer
            #expect(weakObserver != nil)
            observer = nil
            #expect(weakObserver == nil)
        }

        @Test func `environment retains shared default and supports overrides`() {
            var environment = EnvironmentValues()
            let shared = environment.keyboardObserver
            #expect(shared === EnvironmentValues().keyboardObserver)

            let custom = KeyboardObserver()
            environment.keyboardObserver = custom
            #expect(environment.keyboardObserver === custom)
            #expect(EnvironmentValues().keyboardObserver === shared)
            _ = ObserverView().environment(\.keyboardObserver, custom)
        }

        @Test func `views reading the environment observer re-render when visibility changes`() async throws {
            let observer = KeyboardObserver()
            let recorder = RenderRecorder()
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
            window.rootViewController = UIHostingController(
                rootView: RecordingView(recorder: recorder).environment(\.keyboardObserver, observer)
            )
            window.makeKeyAndVisible()
            defer { window.isHidden = true }
            window.layoutIfNeeded()
            #expect(recorder.renderedVisibility.last == false)

            postShow(size: CGSize(width: 320, height: 300))
            try await waitUntil {
                window.layoutIfNeeded()
                return recorder.renderedVisibility.last == true
            }
        }

        @Test func `object will change still fires for observable object call sites`() async throws {
            let observer = KeyboardObserver()
            var changeCount = 0
            let subscription = observer.objectWillChange.sink { changeCount += 1 }
            postShow(size: CGSize(width: 320, height: 300))
            try await waitUntil { observer.visible }
            #expect(changeCount > 0)
            subscription.cancel()
        }

        private func postShow(size: CGSize?) {
            var userInfo: [AnyHashable: Any] = [UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: true)]
            if let size {
                userInfo[UIResponder.keyboardFrameEndUserInfoKey] = NSValue(cgRect: CGRect(origin: .zero, size: size))
            }
            NotificationCenter.default.post(name: UIResponder.keyboardDidShowNotification, object: nil, userInfo: userInfo)
        }

        private func postFrameChange(size: CGSize, isLocal: Bool = true) {
            NotificationCenter.default.post(
                name: UIResponder.keyboardDidChangeFrameNotification,
                object: nil,
                userInfo: [
                    UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: isLocal),
                    UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: CGRect(origin: .zero, size: size))
                ]
            )
        }

        private func postHide(isLocal: Bool = true) {
            NotificationCenter.default.post(
                name: UIResponder.keyboardDidHideNotification,
                object: nil,
                userInfo: [UIResponder.keyboardIsLocalUserInfoKey: NSNumber(value: isLocal)]
            )
        }

        private func waitUntil(_ condition: () -> Bool) async throws {
            let deadline = ContinuousClock.now.advanced(by: .seconds(2))
            while !condition(), ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(condition())
        }

        private struct ObserverView: View {
            @Environment(\.keyboardObserver) private var observer

            var body: some View {
                Text(observer.visible ? "Visible" : "Hidden")
            }
        }

        private final class RenderRecorder {
            var renderedVisibility: [Bool] = []
        }

        private struct RecordingView: View {
            @Environment(\.keyboardObserver) private var observer
            let recorder: RenderRecorder

            var body: some View {
                recorder.renderedVisibility.append(observer.visible)
                return Text(observer.visible ? "Visible" : "Hidden")
            }
        }
    }
#endif
