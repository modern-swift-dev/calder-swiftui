#if canImport(SwiftUI)
    import CalderTheme
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct InputInvalidStateTests {
        @Test func `text inputs show their message only while they are invalid`() throws {
            let message = "Required"
            try expectMessageOnlyWhenInvalid { InputText(text: .constant("Jane"), invalid: $0, invalidMessage: $1 ? message : nil) }
            try expectMessageOnlyWhenInvalid { InputPassword(text: .constant("secret"), invalid: $0, invalidMessage: $1 ? message : nil) }
            try expectMessageOnlyWhenInvalid { InputNumber(value: .constant(12), invalid: $0, invalidMessage: $1 ? message : nil) }
            try expectMessageOnlyWhenInvalid { InputDecimal(value: .constant(12.5), invalid: $0, invalidMessage: $1 ? message : nil) }
        }

        #if !os(watchOS) && !os(tvOS)
            @Test func `text views show their message only while they are invalid`() throws {
                let message = "Required"
                try expectMessageOnlyWhenInvalid { TextView(text: .constant("Notes"), invalid: $0, invalidMessage: $1 ? message : nil, height: 60) }
                if #available(iOS 26, macOS 26, visionOS 26, *) {
                    try expectMessageOnlyWhenInvalid { AttributedTextView(text: .constant("Notes"), invalid: $0, invalidMessage: $1 ? message : nil).frame(height: 100) }
                }
            }

            @Test func `an invalid text view draws its error border even when the border is hidden`() throws {
                let valid = try border(of: TextView(text: .constant(""), displayTextViewBorder: false))
                let invalid = try border(of: TextView(text: .constant(""), invalid: true, displayTextViewBorder: false))
                #expect(redness(of: invalid) > redness(of: valid) + 20)
                #expect(try invalid == border(of: TextView(text: .constant(""), invalid: true)))
            }

            @available(iOS 26, macOS 26, *)
            @Test func `an invalid attributed text view draws its error border even when the border is hidden`() throws {
                let valid = try border(of: AttributedTextView(text: .constant(""), displayTextViewBorder: false))
                let invalid = try border(of: AttributedTextView(text: .constant(""), invalid: true, displayTextViewBorder: false))
                #expect(redness(of: invalid) > redness(of: valid) + 20)
                #expect(try invalid == border(of: AttributedTextView(text: .constant(""), invalid: true)))
            }

            @available(iOS 26, macOS 26, *)
            @Test func `an attributed text view draws its border at rest`() throws {
                let hidden = try border(of: AttributedTextView(text: .constant(""), displayTextViewBorder: false))
                let displayed = try border(of: AttributedTextView(text: .constant("")))
                #expect(!displayed.isClose(to: hidden))
            }
        #endif

        private func expectMessageOnlyWhenInvalid(_ input: (_ invalid: Bool, _ hasMessage: Bool) -> some View) throws {
            let valid = try #require(RenderedBitmap(rendering: input(false, false).frame(width: 300)))
            let validWithMessage = try #require(RenderedBitmap(rendering: input(false, true).frame(width: 300)))
            let invalid = try #require(RenderedBitmap(rendering: input(true, false).frame(width: 300)))
            let invalidWithMessage = try #require(RenderedBitmap(rendering: input(true, true).frame(width: 300)))

            #expect(validWithMessage == valid)
            #expect(invalidWithMessage != invalid)
        }

        private func redness(of pixel: RenderedBitmap.Pixel) -> Int {
            Int(pixel.red) - Int(pixel.green)
        }

        /// The pixel in the middle of the leading border of a text view on a white background.
        private func border(of view: some View) throws -> RenderedBitmap.Pixel {
            let bitmap = try #require(RenderedBitmap(rendering: view.frame(width: 200, height: 100).padding(10).background(.white)))
            return bitmap.pixel(x: 10, y: bitmap.height / 2)
        }
    }
#endif
