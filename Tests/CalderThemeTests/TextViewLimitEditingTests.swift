#if os(iOS)
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing
    import UIKit

    /// Edits the hosted UIKit text view behind each editor, as the keyboard does.
    @Suite(.serialized)
    @MainActor struct TextViewLimitEditingTests {
        @Observable fileprivate final class Model {
            var text = ""
            var maxLength = 5
        }

        private struct PlainContent: View {
            @Bindable var model: Model

            var body: some View {
                TextView(text: $model.text, maxLength: model.maxLength)
            }
        }

        @available(iOS 26, *)
        private struct AttributedContent: View {
            let model: Model
            @State private var text: AttributedString

            init(model: Model) {
                self.model = model
                _text = State(initialValue: AttributedString(model.text))
            }

            var body: some View {
                AttributedTextView(text: $text, maxLength: model.maxLength)
                    .onChange(of: text) { model.text = String(text.characters) }
            }
        }

        enum Editor: CaseIterable {
            case plain
            case attributed
        }

        /// An insertion in place of the selected characters, and the text and caret it should leave.
        struct Edit {
            let text: String
            let selected: Range<Int>
            let insertion: String
            let expected: String
            let caret: Int
        }

        @Test(arguments: Editor.allCases, [
            Edit(text: "abcde", selected: 1 ..< 1, insertion: "X", expected: "abcde", caret: 1),
            Edit(text: "abcd", selected: 1 ..< 1, insertion: "XYZ", expected: "aXbcd", caret: 2),
            Edit(text: "abcde", selected: 1 ..< 3, insertion: "WXYZ", expected: "aWXde", caret: 3),
            Edit(text: "aaaaa", selected: 2 ..< 2, insertion: "a", expected: "aaaaa", caret: 2),
            Edit(text: "abcde", selected: 5 ..< 5, insertion: "X", expected: "abcde", caret: 5),
            Edit(text: "👍👍👍👍👍", selected: 2 ..< 2, insertion: "🎉", expected: "👍👍👍👍👍", caret: 2)
        ])
        func `an insertion over the limit leaves the other text and the caret in place`(editor: Editor, edit: Edit) async throws {
            let model = Model()
            model.text = edit.text
            let window = try makeWindow(editor, model: model)
            defer { window.isHidden = true }
            let textView = try await focusedTextView(in: window)
            select(edit.selected, in: textView)
            await drainUpdates(window)

            textView.insertText(edit.insertion)
            await drainUpdates(window)

            #expect(textView.text == edit.expected)
            #expect(model.text == edit.expected)
            #expect(caret(in: textView) == edit.caret)
        }

        @Test(arguments: Editor.allCases)
        func `text can be composed when there is room for the committed characters`(editor: Editor) async throws {
            let model = Model()
            model.text = "abcd"
            let window = try makeWindow(editor, model: model)
            defer { window.isHidden = true }
            let textView = try await focusedTextView(in: window)
            select(2 ..< 2, in: textView)
            await drainUpdates(window)

            for composed in ["z", "zh", "zhong", "中"] {
                textView.setMarkedText(composed, selectedRange: NSRange(location: composed.utf16.count, length: 0))
                await drainUpdates(window)
                #expect(textView.text == "ab\(composed)cd")
                #expect(textView.markedTextRange != nil)
            }
            textView.unmarkText()
            await drainUpdates(window)

            #expect(textView.text == "ab中cd")
            #expect(model.text == "ab中cd")
            #expect(caret(in: textView) == 3)
        }

        @Test(arguments: Editor.allCases)
        func `composed text over the limit is shortened when it is committed`(editor: Editor) async throws {
            let model = Model()
            model.text = "abcd"
            let window = try makeWindow(editor, model: model)
            defer { window.isHidden = true }
            let textView = try await focusedTextView(in: window)
            select(2 ..< 2, in: textView)
            await drainUpdates(window)

            textView.setMarkedText("zhong", selectedRange: NSRange(location: 5, length: 0))
            await drainUpdates(window)
            textView.unmarkText()

            #expect(await settles(window) { textView.text == "abzcd" && model.text == "abzcd" })
            #expect(caret(in: textView) == 3)
        }

        @Test(arguments: Editor.allCases)
        func `lowering the limit cuts the text`(editor: Editor) async throws {
            let model = Model()
            model.text = "abcde"
            let window = try makeWindow(editor, model: model)
            defer { window.isHidden = true }
            await drainUpdates(window)

            model.maxLength = 3

            #expect(await settles(window) { model.text == "abc" })
            #expect(textView(in: window)?.text == "abc")
        }

        @Test(arguments: Editor.allCases, [(caret: 6, expected: 5), (caret: 2, expected: 2), (caret: 8, expected: 5)])
        func `lowering the limit while editing cuts the end of the text`(editor: Editor, position: (caret: Int, expected: Int)) async throws {
            let model = Model()
            model.text = "abcdefgh"
            model.maxLength = 8
            let window = try makeWindow(editor, model: model)
            defer { window.isHidden = true }
            let textView = try await focusedTextView(in: window)
            select(position.caret ..< position.caret, in: textView)
            await drainUpdates(window)

            model.maxLength = 5

            #expect(await settles(window) { model.text.count == 5 && textView.text.count == 5 })
            #expect(model.text == "abcde")
            #expect(textView.text == "abcde")
            #expect(caret(in: textView) == position.expected)
        }

        private func makeWindow(_ editor: Editor, model: Model) throws -> UIWindow {
            let view: AnyView
            switch editor {
                case .plain:
                    view = AnyView(PlainContent(model: model))
                case .attributed:
                    guard #available(iOS 26, *) else {
                        throw CancellationError()
                    }
                    view = AnyView(AttributedContent(model: model))
            }
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 300))
            window.rootViewController = UIHostingController(rootView: view)
            window.isHidden = false
            window.layoutIfNeeded()
            return window
        }

        private func focusedTextView(in window: UIWindow) async throws -> UITextView {
            let textView = try #require(textView(in: window))
            try #require(textView.becomeFirstResponder())
            await drainUpdates(window)
            return textView
        }

        private func textView(in view: UIView) -> UITextView? {
            view as? UITextView ?? view.subviews.lazy.compactMap { textView(in: $0) }.first
        }

        /// Selects a range counted in characters.
        private func select(_ range: Range<Int>, in textView: UITextView) {
            let text = textView.text ?? ""
            let start = text.index(text.startIndex, offsetBy: range.lowerBound)
            textView.selectedRange = NSRange(start ..< text.index(start, offsetBy: range.count), in: text)
        }

        /// The caret's position counted in characters, or `nil` when text is selected.
        private func caret(in textView: UITextView) -> Int? {
            guard textView.selectedRange.length == 0, let range = Range(textView.selectedRange, in: textView.text) else {
                return nil
            }
            return textView.text[..<range.lowerBound].count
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
    }
#endif
