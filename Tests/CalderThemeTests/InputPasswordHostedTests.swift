#if os(macOS)
    import AppKit
    import CalderTheme
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct InputPasswordHostedTests {
        @Test func `password input hides text by default`() throws {
            let window = makeWindow(InputPassword(text: .constant("secret"), placeholder: "Password"))
            defer { window.close() }
            let content = try #require(window.contentView)

            #expect(textField(in: content) is NSSecureTextField)
        }

        @Test func `password input can opt into revealed entry`() throws {
            let window = makeWindow(InputPassword(text: .constant("secret"), placeholder: "Password", isSecuredEntry: false))
            defer { window.close() }
            let content = try #require(window.contentView)
            let field = try #require(textField(in: content))

            #expect(!(field is NSSecureTextField))
            #expect(field.stringValue == "secret")
        }

        @Test func `revealed password field uses the password content type`() throws {
            let window = makeWindow(InputPassword(text: .constant("secret"), placeholder: "Password", isSecuredEntry: false))
            defer { window.close() }
            let content = try #require(window.contentView)
            let field = try #require(textField(in: content))

            #expect(field.contentType == .password)
        }

        @Test func `the reveal button has no border`() throws {
            let window = makeWindow(InputPassword(text: .constant(""), displayTextViewBorder: false))
            defer { window.close() }
            let content = try #require(window.contentView)
            let representation = try #require(content.bitmapImageRepForCachingDisplay(in: content.bounds))
            content.cacheDisplay(in: content.bounds, to: representation)
            let bitmap = try #require(representation.cgImage.flatMap(RenderedBitmap.init(image:)))
            let scale = bitmap.width / 320

            // The eye is 24 points wide, so a pixel 48 points from the trailing edge shows the border of a wider button.
            let nextToEye = bitmap.pixel(x: 272 * scale, y: bitmap.height / 2)
            let background = bitmap.pixel(x: 200 * scale, y: bitmap.height / 2)

            #expect(background.alpha > 0)
            #expect(nextToEye.isClose(to: background))
        }

        private func makeWindow(_ view: some View) -> NSWindow {
            _ = NSApplication.shared
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 160), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: view)
            window.contentView?.layoutSubtreeIfNeeded()
            return window
        }

        private func textField(in view: NSView) -> NSTextField? {
            if let field = view as? NSTextField, field.placeholderString == "Password" {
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
