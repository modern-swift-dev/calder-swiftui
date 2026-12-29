#if os(iOS)
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct InputFocusTests {
        fileprivate enum Field: Hashable {
            case text
            case password
            case number
        }

        @Observable fileprivate final class Model {
            var field: Field?
        }

        private struct Content: View {
            let model: Model
            @FocusState private var focusedField: Field?

            var body: some View {
                VStack {
                    InputText(text: .constant(""), placeholder: "text")
                        .focused($focusedField, equals: .text)
                    InputPassword(text: .constant(""), placeholder: "password")
                        .focused($focusedField, equals: .password)
                    InputNumber(value: .constant(nil), placeholder: "number")
                        .focused($focusedField, equals: .number)
                }
                .onChange(of: model.field) { focusedField = model.field }
            }
        }

        @Test func `the focused modifier of the parent view moves the focus between inputs`() async {
            let model = Model()
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 300))
            window.rootViewController = UIHostingController(rootView: Content(model: model))
            window.isHidden = false
            window.layoutIfNeeded()
            defer { window.isHidden = true }
            #expect(focusedPlaceholder(in: window) == nil)

            for (field, placeholder) in [(Field.text, "text"), (.password, "password"), (.number, "number"), (.text, "text")] {
                model.field = field
                #expect(await settles(window) { focusedPlaceholder(in: window) == placeholder })
            }

            model.field = nil
            #expect(await settles(window) { focusedPlaceholder(in: window) == nil })
        }

        private func focusedPlaceholder(in view: UIView) -> String? {
            if let field = view as? UITextField, field.isFirstResponder {
                return field.placeholder
            }
            return view.subviews.lazy.compactMap { focusedPlaceholder(in: $0) }.first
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
