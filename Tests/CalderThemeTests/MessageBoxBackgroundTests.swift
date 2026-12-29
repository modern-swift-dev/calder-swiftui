#if canImport(SwiftUI)
    import CalderTheme
    import SwiftUI
    import Testing

    @MainActor struct MessageBoxBackgroundTests {
        @Test func `a custom message box draws the background it is given`() throws {
            let red = Color(.sRGB, red: 1, green: 0, blue: 0)
            let blue = Color(.sRGB, red: 0, green: 0, blue: 1)
            let box = MessageBox(
                variant: .custom(
                    icon: Image(systemName: "star"),
                    background: LinearGradient(stops: [.init(color: red, location: 0.5), .init(color: blue, location: 0.5)], startPoint: .top, endPoint: .bottom),
                    foreground: Color.white
                ),
                title: "Title",
                message: "Message"
            )
            let bitmap = try #require(RenderedBitmap(rendering: box.frame(width: 200)))

            // Inside the trailing padding, away from the text and the rounded corners.
            #expect(bitmap.pixel(x: 192, y: 12).isClose(to: .init(red: 255, green: 0, blue: 0, alpha: 255)))
            #expect(bitmap.pixel(x: 192, y: bitmap.height - 12).isClose(to: .init(red: 0, green: 0, blue: 255, alpha: 255)))
        }
    }
#endif
