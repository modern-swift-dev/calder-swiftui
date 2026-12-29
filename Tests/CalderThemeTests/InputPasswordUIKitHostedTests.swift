#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct InputPasswordUIKitHostedTests {
        @Test func `revealed password field opts out of autocorrection and learned words`() throws {
            let window = makeWindow(InputPassword(text: .constant("secret"), isSecuredEntry: false))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))

            #expect(!field.isSecureTextEntry)
            #expect(field.textContentType == .password)
            #expect(field.autocorrectionType == .no)
            #expect(field.autocapitalizationType == .none)
        }

        @Test(arguments: [true, false])
        func `toggling visibility while editing keeps the focus and the text`(isSecuredEntry: Bool) async throws {
            let window = makeWindow(InputPassword(text: .constant("secret"), isSecuredEntry: isSecuredEntry))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))
            try #require(field.becomeFirstResponder())
            await drainUpdates(window)

            for expected in [!isSecuredEntry, isSecuredEntry] {
                try toggleVisibility(in: window)
                #expect(await settles(window) { textField(in: window)?.isSecureTextEntry == expected })
                #expect(await settles(window) { textField(in: window)?.isFirstResponder == true })
                await drainUpdates(window)
                let current = try #require(textField(in: window))
                #expect(current.isFirstResponder)
                #expect(current.text == "secret")
            }
        }

        @Test func `toggling visibility without focus doesn't start editing`() async throws {
            let window = makeWindow(InputPassword(text: .constant("secret")))
            defer { window.isHidden = true }

            try toggleVisibility(in: window)
            #expect(await settles(window) { textField(in: window)?.isSecureTextEntry == false })
            await drainUpdates(window)

            #expect(textField(in: window)?.isFirstResponder == false)
        }

        @Test func `activating the form row doesn't reveal the password`() async throws {
            let window = makeWindow(
                Form {
                    FormField(name: "Secret") {
                        InputPassword(text: .constant("secret"), placeholder: "Password")
                    }
                }
            )
            defer { window.isHidden = true }
            let list = try #require(firstView(UICollectionView.self, in: window))
            try #require(textField(in: window)?.isSecureTextEntry == true)
            let row = IndexPath(item: 0, section: 0)

            if list.delegate?.collectionView?(list, canPerformPrimaryActionForItemAt: row) == true {
                list.delegate?.collectionView?(list, performPrimaryActionForItemAt: row)
            }
            await drainUpdates(window)
            #expect(textField(in: window)?.isSecureTextEntry == true)

            try toggleVisibility(in: window)
            #expect(await settles(window) { textField(in: window)?.isSecureTextEntry == false })
        }

        @Test func `the chosen content type applies whether or not the password is visible`() async throws {
            let window = makeWindow(InputPassword(text: .constant("secret"), contentType: .newPassword))
            defer { window.isHidden = true }
            #expect(textField(in: window)?.textContentType == .newPassword)

            try toggleVisibility(in: window)

            #expect(await settles(window) { textField(in: window)?.isSecureTextEntry == false })
            let field = try #require(textField(in: window))
            #expect(field.textContentType == .newPassword)
            #expect(field.autocorrectionType == .no)
            #expect(field.autocapitalizationType == .none)
        }

        @Test func `a hidden password field keeps the content type set by an outer modifier`() {
            let window = makeWindow(InputPassword(text: .constant("secret")).textContentType(.newPassword))
            defer { window.isHidden = true }

            #expect(textField(in: window)?.textContentType == .newPassword)
        }

        /// Activates the eye button as VoiceOver does.
        private func toggleVisibility(in window: UIWindow) throws {
            try #require(AccessibilityTree.activate("Show password", in: window) || AccessibilityTree.activate("Hide password", in: window))
        }

        private func firstView<View: UIView>(_ type: View.Type, in view: UIView) -> View? {
            view as? View ?? view.subviews.lazy.compactMap { firstView(type, in: $0) }.first
        }

        private func settles(_ window: UIWindow, until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< 50 {
                window.layoutIfNeeded()
                if condition() {
                    return true
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }

        private func drainUpdates(_ window: UIWindow) async {
            for _ in 0 ..< 5 {
                window.layoutIfNeeded()
                try? await Task.sleep(for: .milliseconds(10))
            }
        }

        private func makeWindow(_ view: some View) -> UIWindow {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 160))
            window.rootViewController = UIHostingController(rootView: view)
            window.isHidden = false
            window.layoutIfNeeded()
            return window
        }

        private func textField(in view: UIView) -> UITextField? {
            if let field = view as? UITextField {
                return field
            }
            for subview in view.subviews {
                if let field = textField(in: subview) {
                    return field
                }
            }
            return nil
        }

    }
#endif
