#if os(macOS)
    import AppKit
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing

    /// Edits the hosted AppKit text view behind each editor, as the keyboard does.
    @Suite(.serialized)
    @MainActor struct TextViewLimitEditingHostedTests {
        @Observable fileprivate final class Model {
            var text = "abcd"
        }

        private struct PlainContent: View {
            @Bindable var model: Model

            var body: some View {
                TextView(text: $model.text, maxLength: 5)
            }
        }

        @available(macOS 26, *)
        private struct AttributedContent: View {
            let model: Model
            @State private var text = AttributedString("abcd")

            var body: some View {
                AttributedTextView(text: $text, maxLength: 5)
                    .onChange(of: text) { model.text = String(text.characters) }
                    .onChange(of: model.text) { text = AttributedString(model.text) }
            }
        }

        @Test func `text view shortens an insertion over the limit at the caret`() async throws {
            let model = Model()
            try await expectShortenedInsertion(in: PlainContent(model: model), model: model)
        }

        @available(macOS 26, *)
        @Test func `attributed text view shortens an insertion over the limit at the caret`() async throws {
            let model = Model()
            try await expectShortenedInsertion(in: AttributedContent(model: model), model: model)
        }

        @Test func `text can be composed in a text view near the limit`() async throws {
            let model = Model()
            try await expectComposition(in: PlainContent(model: model), model: model)
        }

        @available(macOS 26, *)
        @Test func `text can be composed in an attributed text view near the limit`() async throws {
            let model = Model()
            try await expectComposition(in: AttributedContent(model: model), model: model)
        }

        @Test func `text view cuts the end of assigned text while another text view is edited`() async throws {
            let model = Model()
            try await expectCutAssignment(in: PlainContent(model: model), model: model)
        }

        @available(macOS 26, *)
        @Test func `attributed text view cuts the end of assigned text while another text view is edited`() async throws {
            let model = Model()
            try await expectCutAssignment(in: AttributedContent(model: model), model: model)
        }

        private func expectCutAssignment(in view: some View, model: Model) async throws {
            let window = makeWindow(view)
            defer { window.close() }
            let otherWindow = makeWindow(TextEditor(text: .constant("A longer text")))
            defer { otherWindow.close() }
            let otherTextView = try await focusedTextView(in: otherWindow)
            for location in [13, 2] {
                otherTextView.setSelectedRange(NSRange(location: location, length: 0))
                await drainUpdates(window)

                model.text = "abXYZcd"

                #expect(await settles(window) { model.text == "abXYZ" })
                model.text = "abcd"
                await drainUpdates(window)
            }
        }

        private func expectShortenedInsertion(in view: some View, model: Model) async throws {
            let window = makeWindow(view)
            defer { window.close() }
            let textView = try await focusedTextView(in: window)
            textView.setSelectedRange(NSRange(location: 1, length: 0))
            await drainUpdates(window)

            textView.insertText("XYZ", replacementRange: textView.selectedRange())

            #expect(await settles(window) { textView.string == "aXbcd" && model.text == "aXbcd" })
            #expect(textView.selectedRange() == NSRange(location: 2, length: 0))
        }

        private func expectComposition(in view: some View, model: Model) async throws {
            let window = makeWindow(view)
            defer { window.close() }
            let textView = try await focusedTextView(in: window)
            textView.setSelectedRange(NSRange(location: 2, length: 0))
            await drainUpdates(window)

            for composed in ["z", "zh", "zhong"] {
                textView.setMarkedText(
                    composed,
                    selectedRange: NSRange(location: composed.utf16.count, length: 0),
                    replacementRange: NSRange(location: NSNotFound, length: 0)
                )
                await drainUpdates(window)
                #expect(textView.string == "ab\(composed)cd")
                #expect(textView.hasMarkedText())
            }
            textView.insertText("中文", replacementRange: NSRange(location: NSNotFound, length: 0))

            #expect(await settles(window) { textView.string == "ab中cd" && model.text == "ab中cd" })
            #expect(textView.selectedRange() == NSRange(location: 3, length: 0))
        }

        private func makeWindow(_ view: some View) -> NSWindow {
            _ = NSApplication.shared
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 200), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: view)
            window.contentView?.layoutSubtreeIfNeeded()
            return window
        }

        private func focusedTextView(in window: NSWindow) async throws -> NSTextView {
            let content = try #require(window.contentView)
            try #require(await settles(window) { textView(in: content) != nil })
            let textView = try #require(textView(in: content))
            try #require(window.makeFirstResponder(textView))
            await drainUpdates(window)
            return textView
        }

        private func textView(in view: NSView) -> NSTextView? {
            view as? NSTextView ?? view.subviews.lazy.compactMap { textView(in: $0) }.first
        }

        private func settles(_ window: NSWindow, until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< 50 {
                window.contentView?.layoutSubtreeIfNeeded()
                if condition() {
                    return true
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }

        private func drainUpdates(_ window: NSWindow) async {
            for _ in 0 ..< 5 {
                window.contentView?.layoutSubtreeIfNeeded()
                try? await Task.sleep(for: .milliseconds(10))
            }
        }
    }
#endif
