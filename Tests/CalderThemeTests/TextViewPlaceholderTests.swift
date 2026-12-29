#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct TextViewPlaceholderTests {
        @Test func `touches on the text view placeholder reach the editor`() throws {
            try expectPlaceholderTouchesReachEditor(in: TextView(text: .constant(""), placeholder: "Describe the problem"))
        }

        @available(iOS 26, *)
        @Test func `touches on the attributed text view placeholder reach the editor`() throws {
            try expectPlaceholderTouchesReachEditor(in: AttributedTextView(text: .constant(AttributedString()), placeholder: "Describe the problem"))
        }

        private func expectPlaceholderTouchesReachEditor(in view: some View) throws {
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 200))
            window.rootViewController = UIHostingController(rootView: view)
            window.isHidden = false
            window.layoutIfNeeded()
            defer { window.isHidden = true }
            let editor = try #require(textView(in: window))
            let frame = editor.convert(editor.bounds, to: window)

            // The placeholder starts near the editor's top leading corner, and x 280 is beside its text.
            for x in [20, 60, 280] as [CGFloat] {
                let hit = window.hitTest(CGPoint(x: frame.minX + x, y: frame.minY + 16), with: nil)
                #expect(hit?.isDescendant(of: editor) == true, "x \(x)")
            }
        }

        private func textView(in view: UIView) -> UITextView? {
            view as? UITextView ?? view.subviews.lazy.compactMap { textView(in: $0) }.first
        }
    }
#endif
