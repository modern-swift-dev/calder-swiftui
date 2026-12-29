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
            var integer: Int64? = 1_293_456
            var locale = Locale(identifier: "en_US")
            /// The largest value the binding stores.
            var maximum = Double.greatestFiniteMagnitude
        }

        private struct Content: View {
            let model: Model

            var body: some View {
                InputNumber(value: Binding(get: { model.number }, set: { model.number = min($0, model.maximum) }), placeholder: "Number")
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

        private struct IntegerContent: View {
            @Bindable var model: Model

            var body: some View {
                InputNumber(value: $model.integer, placeholder: "Integer")
            }
        }

        @Test func `double field shows the stored value when the binding clamps`() async throws {
            let model = Model()
            model.maximum = 100
            let window = makeWindow(Content(model: model))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))

            for text in ["150", "1000"] {
                field.text = text
                sendEditingChanged(field)
                await drainUpdates(window)
                #expect(field.text == "100")
                #expect(model.number == 100)
            }

            for text in ["100.", "-", "-.", "-1."] {
                field.text = text
                sendEditingChanged(field)
                await drainUpdates(window)
                #expect(field.text == text)
            }
        }

        @Test func `double field reformats its text when it loses focus`() async throws {
            let model = Model()
            let window = makeWindow(Content(model: model))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))
            try #require(field.becomeFirstResponder())
            await drainUpdates(window)

            field.text = "-"
            sendEditingChanged(field)
            await drainUpdates(window)
            #expect(field.text == "-")
            field.resignFirstResponder()

            #expect(await settles(window) { field.text == "12.5" })
            #expect(model.number == 12.5)
        }

        @Test(arguments: [true, false])
        func `rejecting a character leaves the caret where it was`(isInteger: Bool) async throws {
            let model = Model()
            model.number = 1_293_456
            let window = makeWindow(isInteger ? AnyView(IntegerContent(model: model)) : AnyView(Content(model: model)))
            defer { window.isHidden = true }
            let field = try #require(textField(in: window))
            try #require(await settles(window) { field.text == "1293456" })
            try #require(field.becomeFirstResponder())
            let caret = try #require(field.position(from: field.beginningOfDocument, offset: 2))
            field.selectedTextRange = field.textRange(from: caret, to: caret)
            await drainUpdates(window)

            field.insertText("x")
            sendEditingChanged(field)
            #expect(await settles(window) { field.text == "1293456" })
            await drainUpdates(window)
            #expect(caretOffset(field) == 2)

            field.insertText("7")
            sendEditingChanged(field)
            #expect(await settles(window) { field.text == "12793456" })
            await drainUpdates(window)
            #expect(caretOffset(field) == 3)
        }

        private func caretOffset(_ field: UITextField) -> Int? {
            field.selectedTextRange.map { field.offset(from: field.beginningOfDocument, to: $0.start) }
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
