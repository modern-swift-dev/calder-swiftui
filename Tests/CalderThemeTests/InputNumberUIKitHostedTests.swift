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
