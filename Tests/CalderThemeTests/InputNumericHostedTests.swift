#if os(macOS)
    import AppKit
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct InputNumericHostedTests {
        @Observable fileprivate final class Model {
            var integer: Int64? = 12
            var decimal: Double? = 12.5
            var locale = Locale(identifier: "en_US")
            var maxIntegerDigits = 15
            /// The largest value the bindings store.
            var maximum = Int64.max
            /// The number the bindings store when the fields are cleared.
            var clearedValue: Int64?
        }

        private struct Content: View {
            let model: Model

            var body: some View {
                VStack {
                    InputNumber(
                        value: Binding(get: { model.integer }, set: { model.integer = $0.map { min($0, model.maximum) } ?? model.clearedValue }),
                        placeholder: "Integer",
                        maxIntegerDigits: model.maxIntegerDigits
                    )
                    InputDecimal(
                        value: Binding(get: { model.decimal }, set: { model.decimal = $0.map { min($0, Double(model.maximum)) } ?? model.clearedValue.map(Double.init) }),
                        placeholder: "Decimal",
                        maxFractionDigits: 2
                    )
                }
                .environment(\.locale, model.locale)
            }
        }

        @Test func `parent binding changes update mounted numeric fields`() async throws {
            let model = Model()
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))
            #expect(integer.stringValue == "12")
            #expect(decimal.stringValue == "12.5")

            model.integer = 34
            model.decimal = 34.25
            #expect(await settles(content) { integer.stringValue == "34" && decimal.stringValue == "34.25" })

            model.integer = nil
            model.decimal = nil
            #expect(await settles(content) { integer.stringValue.isEmpty && decimal.stringValue.isEmpty })

            model.decimal = 12.346
            #expect(await settles(content) { decimal.stringValue == "12.35" })
            await drainUpdates(content)
            #expect(model.decimal == 12.346)
        }

        @Test func `mounted numeric fields preserve a minus sign while typing`() async throws {
            let model = Model()
            model.integer = nil
            model.decimal = nil
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            edit(integer, text: "-")
            edit(decimal, text: "-")
            await drainUpdates(content)
            #expect(integer.stringValue == "-")
            #expect(decimal.stringValue == "-")
            #expect(model.integer == nil)
            #expect(model.decimal == nil)

            edit(integer, text: "-1")
            edit(decimal, text: "-1")
            #expect(await settles(content) { model.integer == -1 && model.decimal == -1 })
            edit(integer, text: "-12")
            edit(decimal, text: "-12.5")
            #expect(await settles(content) { model.integer == -12 && model.decimal == -12.5 })
            #expect(integer.stringValue == "-12")
            #expect(decimal.stringValue == "-12.5")
        }

        @Test func `mounted decimal field keeps a leading separator while typing`() async throws {
            let model = Model()
            model.decimal = nil
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Decimal") != nil })
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            edit(decimal, text: ".")
            await drainUpdates(content)
            #expect(decimal.stringValue == ".")
            #expect(model.decimal == nil)

            edit(decimal, text: ".5")
            #expect(await settles(content) { model.decimal == 0.5 })
            #expect(decimal.stringValue == ".5")
        }

        @Test func `mounted decimal field reads grouping separators of the environment locale`() async throws {
            let model = Model()
            model.decimal = nil
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Decimal") != nil })
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            for text in ["1", "1,", "1,2", "1,23", "1,234"] {
                edit(decimal, text: text)
                await drainUpdates(content)
            }

            #expect(model.decimal == 1234)
            #expect(decimal.stringValue == "1234")
        }

        @Test(arguments: [
            ("fr_FR", 12.5, "12,5", "7,25", 7.25),
            ("ar_EG", 12.5, "\u{661}\u{662}\u{66B}\u{665}", "\u{667}\u{66B}\u{662}\u{665}", 7.25),
            ("fa_IR", 12.5, "\u{6F1}\u{6F2}\u{66B}\u{6F5}", "\u{6F7}\u{66B}\u{6F2}\u{6F5}", 7.25),
            ("en_US", 12.5, "12.5", "\u{667}\u{66B}\u{662}\u{665}", 7.25)
        ])
        func `mounted decimal field displays and parses numbers in the environment locale`(
            localeIdentifier: String,
            value: Double,
            displayed: String,
            typed: String,
            stored: Double
        ) async throws {
            let model = Model()
            model.locale = Locale(identifier: localeIdentifier)
            model.decimal = value
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Decimal") != nil })
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            #expect(await settles(content) { decimal.stringValue == displayed })
            #expect(model.decimal == value)

            edit(decimal, text: typed)
            #expect(await settles(content) { model.decimal == stored })
            #expect(decimal.stringValue == typed)
        }

        @Test func `mounted decimal field reformats its text when the environment locale changes`() async throws {
            let model = Model()
            model.locale = Locale(identifier: "fr_FR")
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Decimal") != nil })
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))
            #expect(await settles(content) { decimal.stringValue == "12,5" })

            model.locale = Locale(identifier: "en_US")

            #expect(await settles(content) { decimal.stringValue == "12.5" })
            #expect(model.decimal == 12.5)
        }

        @Test(arguments: [(123_456, "12345", 12345), (-123_456, "123456", 123_456), (-123_456, "-12345", -12345)] as [(Int64, String, Int64)])
        func `mounted integer field accepts deletions from a number over the digit limit`(value: Int64, edited: String, stored: Int64) async throws {
            let model = Model()
            model.maxIntegerDigits = 4
            model.integer = value
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))

            edit(integer, text: edited)
            #expect(await settles(content) { model.integer == stored })
            #expect(integer.stringValue == edited)

            edit(integer, text: edited + "7")
            #expect(await settles(content) { integer.stringValue == edited })
            #expect(model.integer == stored)
        }

        @Test func `mounted integer field rejects a deletion that leaves a number too large to store`() async throws {
            let model = Model()
            model.integer = Int64.min
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))

            edit(integer, text: "9223372036854775808")

            #expect(await settles(content) { integer.stringValue == "-9223372036854775808" })
            #expect(model.integer == Int64.min)
        }

        @Test(arguments: [
            ("he_IL", "\u{200E}-3", "\u{200E}-", "\u{200E}"),
            ("ar_EG", "\u{61C}-\u{663}", "\u{61C}-", "\u{61C}"),
            ("fa_IR", "\u{200E}\u{2212}\u{6F3}", "\u{200E}\u{2212}", "\u{200E}")
        ])
        func `mounted decimal field accepts deleting a negative number with a direction mark`(
            localeIdentifier: String,
            displayed: String,
            withoutDigit: String,
            withoutSign: String
        ) async throws {
            let model = Model()
            model.locale = Locale(identifier: localeIdentifier)
            model.decimal = -3
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Decimal") != nil })
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))
            #expect(await settles(content) { decimal.stringValue == displayed })

            edit(decimal, text: withoutDigit)
            #expect(await settles(content) { model.decimal == nil })
            #expect(decimal.stringValue == withoutDigit)

            edit(decimal, text: withoutSign)
            await drainUpdates(content)
            #expect(decimal.stringValue == withoutSign)
            #expect(model.decimal == nil)
        }

        @Test(arguments: ["12\n", "12\r\n", "\n12", "12\t"])
        func `mounted numeric fields store a pasted number with a line break`(pasted: String) async throws {
            let model = Model()
            model.integer = 7
            model.decimal = 7
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            edit(integer, text: pasted)
            edit(decimal, text: pasted)

            #expect(await settles(content) { model.integer == 12 && model.decimal == 12 })
            #expect(await settles(content) { integer.stringValue == "12" && decimal.stringValue == "12" })
        }

        @Test(arguments: ["en_US", "fr_FR"], ["12\n34", "12\r\n34", "12\n345\n"])
        func `mounted numeric fields reject pasted text with several numbers`(localeIdentifier: String, pasted: String) async throws {
            let model = Model()
            model.locale = Locale(identifier: localeIdentifier)
            model.integer = 7
            model.decimal = 7
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            edit(integer, text: pasted)
            edit(decimal, text: pasted)
            await drainUpdates(content)

            #expect(integer.stringValue == "7")
            #expect(decimal.stringValue == "7")
            #expect(model.integer == 7)
            #expect(model.decimal == 7)
        }

        private struct StateContent: View {
            @State private var integer: Int64? = 100
            @State private var decimal: Double? = 100

            var body: some View {
                VStack {
                    InputNumber(value: $integer, placeholder: "Integer")
                    InputDecimal(value: $decimal, placeholder: "Decimal")
                }
            }
        }

        @Test func `numeric fields bound to view state keep the typed text`() async throws {
            let window = makeWindow(StateContent())
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            for text in ["007", "-", "-1"] {
                edit(integer, text: text)
                await drainUpdates(content)
                #expect(integer.stringValue == text)
            }
            for text in ["1.", "1.50", "-.", "-.5"] {
                edit(decimal, text: text)
                await drainUpdates(content)
                #expect(decimal.stringValue == text)
            }
        }

        @Test(arguments: ["Integer", "Decimal"])
        func `numeric fields keep a lone sign when the binding replaces an absent value`(placeholder: String) async throws {
            let model = Model()
            model.clearedValue = 0
            model.integer = 5
            model.decimal = 5
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: placeholder) != nil })
            let field = try #require(textField(in: content, placeholder: placeholder))
            try #require(window.makeFirstResponder(field))
            let editor = try #require(field.currentEditor() as? NSTextView)
            await drainUpdates(content)

            editor.insertText("-", replacementRange: NSRange(location: 0, length: 1))
            await drainUpdates(content)
            #expect(editor.string == "-")
            #expect(model.integer == 0 || model.decimal == 0)

            editor.insertText("", replacementRange: NSRange(location: 0, length: 1))
            #expect(await settles(content) { editor.string == "0" })
        }

        @Test(arguments: ["Integer", "Decimal"])
        func `binding changes replace the text of a focused numeric field`(placeholder: String) async throws {
            let model = Model()
            model.integer = 123_456
            model.decimal = 123_456
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: placeholder) != nil })
            let field = try #require(textField(in: content, placeholder: placeholder))
            try #require(window.makeFirstResponder(field))
            let editor = try #require(field.currentEditor() as? NSTextView)
            editor.setSelectedRange(NSRange(location: 6, length: 0))
            await drainUpdates(content)

            model.integer = 7
            model.decimal = 7
            #expect(await settles(content) { editor.string == "7" })
            await drainUpdates(content)

            editor.insertText("8", replacementRange: editor.selectedRange())
            #expect(await settles(content) { model.integer == 78 || model.decimal == 78 })
        }

        @Test func `mounted numeric fields show the stored value when the binding clamps`() async throws {
            let model = Model()
            model.maximum = 100
            model.integer = nil
            model.decimal = nil
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            for text in ["1", "15", "150", "1000", "999"] {
                edit(integer, text: text)
                edit(decimal, text: text)
                await drainUpdates(content)
            }

            #expect(integer.stringValue == "100")
            #expect(decimal.stringValue == "100")
            #expect(model.integer == 100)
            #expect(model.decimal == 100)
        }

        @Test func `mounted decimal field keeps partial input when the binding clamps`() async throws {
            let model = Model()
            model.maximum = 100
            model.decimal = 100
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Decimal") != nil })
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            for text in ["100.", "-", "-.", "-.0", "-1.", "-1.0"] {
                edit(decimal, text: text)
                await drainUpdates(content)
                #expect(decimal.stringValue == text)
            }
            #expect(model.decimal == -1)
        }

        @Test(arguments: ["Integer", "Decimal"])
        func `rejecting a character leaves the caret where it was`(placeholder: String) async throws {
            let model = Model()
            model.integer = 1_293_456
            model.decimal = 1_293_456
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: placeholder) != nil })
            let field = try #require(textField(in: content, placeholder: placeholder))
            try #require(window.makeFirstResponder(field))
            let editor = try #require(field.currentEditor() as? NSTextView)
            editor.setSelectedRange(NSRange(location: 2, length: 0))
            await drainUpdates(content)

            editor.insertText("x", replacementRange: editor.selectedRange())
            #expect(await settles(content) { editor.string == "1293456" })
            await drainUpdates(content)
            #expect(editor.selectedRange() == NSRange(location: 2, length: 0))

            editor.insertText("7", replacementRange: editor.selectedRange())
            #expect(await settles(content) { editor.string == "12793456" })
            #expect(editor.selectedRange() == NSRange(location: 3, length: 0))
        }

        @Test func `rejecting a character is safe while the caret is in a longer text elsewhere`() async throws {
            let model = Model()
            model.decimal = 1
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Decimal") != nil })
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))
            let otherWindow = makeWindow(TextEditor(text: .constant("A longer text")))
            defer { otherWindow.close() }
            let otherContent = try #require(otherWindow.contentView)
            let editor = try #require(textView(in: otherContent))
            try #require(otherWindow.makeFirstResponder(editor))
            editor.setSelectedRange(NSRange(location: 13, length: 0))
            await drainUpdates(content)

            edit(decimal, text: "1,")

            #expect(await settles(content) { decimal.stringValue == "1" })
            #expect(model.decimal == 1)
        }

        @Test func `numeric fields reformat their text when they lose focus`() async throws {
            let model = Model()
            model.integer = 5
            model.decimal = 5
            let window = makeWindow(model: model)
            defer { window.close() }
            let content = try #require(window.contentView)
            try #require(await settles(content) { textField(in: content, placeholder: "Integer") != nil })
            let integer = try #require(textField(in: content, placeholder: "Integer"))
            let decimal = try #require(textField(in: content, placeholder: "Decimal"))

            for (field, typed, displayed) in [(integer, "-", ""), (integer, "007", "7"), (decimal, "-", ""), (decimal, "1.50", "1.5")] {
                try #require(window.makeFirstResponder(field))
                let editor = try #require(field.currentEditor() as? NSTextView)
                await drainUpdates(content)
                editor.insertText(typed, replacementRange: NSRange(location: 0, length: editor.string.utf16.count))
                await drainUpdates(content)
                #expect(editor.string == typed)

                window.makeFirstResponder(nil)

                #expect(await settles(content) { field.stringValue == displayed }, "\(typed)")
            }
        }

        private func makeWindow(model: Model) -> NSWindow {
            makeWindow(Content(model: model))
        }

        private func makeWindow(_ view: some View) -> NSWindow {
            _ = NSApplication.shared
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 160), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: view)
            window.contentView?.layoutSubtreeIfNeeded()
            return window
        }

        private func textField(in view: NSView, placeholder: String) -> NSTextField? {
            if let field = view as? NSTextField, field.placeholderString == placeholder {
                return field
            }
            for subview in view.subviews {
                if let field = textField(in: subview, placeholder: placeholder) {
                    return field
                }
            }
            return nil
        }

        private func textView(in view: NSView) -> NSTextView? {
            view as? NSTextView ?? view.subviews.lazy.compactMap { textView(in: $0) }.first
        }

        private func edit(_ field: NSTextField, text: String) {
            field.stringValue = text
            field.delegate?.controlTextDidChange?(Notification(name: NSControl.textDidChangeNotification, object: field))
        }

        private func settles(_ content: NSView, until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< 50 {
                content.layoutSubtreeIfNeeded()
                if condition() {
                    return true
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }

        private func drainUpdates(_ content: NSView) async {
            for _ in 0 ..< 5 {
                content.layoutSubtreeIfNeeded()
                try? await Task.sleep(for: .milliseconds(10))
            }
        }
    }
#endif
