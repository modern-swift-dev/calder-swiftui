#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct FormFieldResponsiveSizeClassTests {
        private struct Content: View {
            let recorder: AdaptiveStackTests.Recorder
            @State private var text = "Ada"

            var body: some View {
                FormFieldResponsive(name: "Name") { _ in
                    AdaptiveStackTests.StatefulChild(recorder: recorder)
                    TextField("placeholder", text: $text)
                }
            }
        }

        @Test func `a text field being edited keeps its focus, text and state when the size class changes`() throws {
            let recorder = AdaptiveStackTests.Recorder()
            let controller = UIHostingController(rootView: Content(recorder: recorder))
            controller.traitOverrides.horizontalSizeClass = .compact
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 300))
            window.rootViewController = controller
            window.isHidden = false
            window.layoutIfNeeded()
            defer { window.isHidden = true }

            let field = try #require(textField(in: window))
            #expect(field.becomeFirstResponder())
            field.insertText(" Lovelace")
            sendEditingChanged(field)
            window.layoutIfNeeded()
            let compactX = field.convert(CGPoint.zero, to: window).x

            controller.traitOverrides.horizontalSizeClass = .regular
            window.layoutIfNeeded()

            #expect(textField(in: window) === field)
            #expect(field.isFirstResponder)
            #expect(field.text == "Ada Lovelace")
            #expect(Set(recorder.tokens).count == 1)
            // The name now sits beside the field, so the layout did change.
            #expect(field.convert(CGPoint.zero, to: window).x > compactX)
        }

        /// Reports an edit to SwiftUI. Without a host app, `sendActions(for:)` doesn't reach the targets.
        private func sendEditingChanged(_ field: UITextField) {
            for target in field.allTargets {
                for action in field.actions(forTarget: target, forControlEvent: .editingChanged) ?? [] {
                    (target as AnyObject).perform(Selector(action), with: field)
                }
            }
        }

        private func textField(in view: UIView) -> UITextField? {
            (view as? UITextField) ?? view.subviews.lazy.compactMap { textField(in: $0) }.first
        }
    }
#endif
