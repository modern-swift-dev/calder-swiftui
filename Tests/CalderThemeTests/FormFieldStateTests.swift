#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    /// Edits a text field in a form field, then switches the form field's layout.
    @Suite(.serialized)
    @MainActor struct FormFieldStateTests {
        private struct Editor: View {
            let recorder: AdaptiveStackTests.Recorder
            @Binding var text: String

            var body: some View {
                AdaptiveStackTests.StatefulChild(recorder: recorder)
                TextField("placeholder", text: $text)
            }
        }

        private struct ResponsiveContent: View {
            let recorder: AdaptiveStackTests.Recorder
            @State private var text = "Ada"

            var body: some View {
                FormFieldResponsive(name: "Name") { _ in Editor(recorder: recorder, text: $text) }
            }
        }

        private struct Content: View {
            let recorder: AdaptiveStackTests.Recorder
            @State private var text = "Ada"

            var body: some View {
                FormField(name: "Name") { Editor(recorder: recorder, text: $text) }
            }
        }

        @Test func `a responsive form field keeps the focus, text and state of its content when the size class changes`() throws {
            let recorder = AdaptiveStackTests.Recorder()
            let origins = try editedFieldOrigins(
                in: ResponsiveContent(recorder: recorder),
                from: { $0.horizontalSizeClass = .compact },
                to: { $0.horizontalSizeClass = .regular }
            )

            #expect(Set(recorder.tokens).count == 1)
            // The name moves from above the field to beside it.
            #expect(origins.after.x > origins.before.x)
        }

        @Test func `a form field keeps the focus, text and state of its content when the text size changes`() throws {
            let recorder = AdaptiveStackTests.Recorder()
            let origins = try editedFieldOrigins(
                in: Content(recorder: recorder),
                from: { $0.preferredContentSizeCategory = .large },
                to: { $0.preferredContentSizeCategory = .accessibilityMedium }
            )

            #expect(Set(recorder.tokens).count == 1)
            // The name moves from beside the field to above it.
            #expect(origins.after.x < origins.before.x)
        }

        /// Types in the text field of `view`, switches its traits, and expects the field to keep its focus and text.
        /// - Returns: The position of the text field before and after the switch.
        private func editedFieldOrigins(
            in view: some View,
            from initialTraits: (inout UITraitOverrides) -> Void,
            to finalTraits: (inout UITraitOverrides) -> Void
        ) throws -> (before: CGPoint, after: CGPoint) {
            let controller = UIHostingController(rootView: view)
            initialTraits(&controller.traitOverrides)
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
            let before = field.convert(CGPoint.zero, to: window)

            finalTraits(&controller.traitOverrides)
            window.layoutIfNeeded()

            #expect(textField(in: window) === field)
            #expect(field.isFirstResponder)
            #expect(field.text == "Ada Lovelace")
            return (before, field.convert(CGPoint.zero, to: window))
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
