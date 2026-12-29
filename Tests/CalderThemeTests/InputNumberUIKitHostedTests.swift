#if os(iOS)
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct InputNumberUIKitHostedTests {
        @Observable fileprivate final class Model {
            var number = 12.5
            var locale = Locale(identifier: "en_US")
        }

        private struct Content: View {
            @Bindable var model: Model

            var body: some View {
                InputNumber(value: $model.number, placeholder: "Number")
                    .environment(\.locale, model.locale)
            }
        }

        @Test func `double field displays its first value in the environment locale`() async throws {
            let model = Model()
            model.locale = Locale(identifier: "fr_FR")
            let window = makeWindow(Content(model: model))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))

            #expect(await settles(window) { field.text == "12,5" })
            #expect(model.number == 12.5)
        }

        @Test func `double field reformats its text when the environment locale changes`() async throws {
            let model = Model()
            model.locale = Locale(identifier: "fr_FR")
            let window = makeWindow(Content(model: model))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))
            model.number = 13.5
            #expect(await settles(window) { field.text == "13,5" })

            model.locale = Locale(identifier: "en_US")

            #expect(await settles(window) { field.text == "13.5" })
            #expect(model.number == 13.5)
        }

        @Test(arguments: [
            ("he_IL", "\u{200E}-3", "\u{200E}-", "\u{200E}"),
            ("ar_EG", "\u{61C}-\u{663}", "\u{61C}-", "\u{61C}"),
            ("fa_IR", "\u{200E}\u{2212}\u{6F3}", "\u{200E}\u{2212}", "\u{200E}")
        ])
        func `double field accepts deleting a negative number with a direction mark`(
            localeIdentifier: String,
            displayed: String,
            withoutDigit: String,
            withoutSign: String
        ) async throws {
            let model = Model()
            model.locale = Locale(identifier: localeIdentifier)
            model.number = -3
            let window = makeWindow(Content(model: model))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))
            #expect(await settles(window) { field.text == displayed })
            field.becomeFirstResponder()

            field.deleteBackward()
            sendEditingChanged(field)
            await drainUpdates(window)
            #expect(field.text == withoutDigit)

            field.deleteBackward()
            sendEditingChanged(field)
            #expect(await settles(window) { model.number == 0 })
            #expect(field.text == withoutSign)
        }

        @Test func `double field stores a pasted number with a line break`() async throws {
            let model = Model()
            let window = makeWindow(Content(model: model))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))

            field.text = "12\n"
            sendEditingChanged(field)

            #expect(await settles(window) { model.number == 12 && field.text == "12" })
        }

        /// Reports an edit to SwiftUI. Without a host app, `sendActions(for:)` doesn't reach the targets.
        private func sendEditingChanged(_ field: UITextField) {
            for target in field.allTargets {
                for action in field.actions(forTarget: target, forControlEvent: .editingChanged) ?? [] {
                    (target as AnyObject).perform(Selector(action), with: field)
                }
            }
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
    }
#endif
