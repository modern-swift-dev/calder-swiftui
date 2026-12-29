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
        }

        private struct Content: View {
            let model: Model

            var body: some View {
                VStack {
                    InputNumber(value: Binding(get: { model.integer }, set: { model.integer = $0 }), placeholder: "Integer", maxIntegerDigits: model.maxIntegerDigits)
                    InputDecimal(value: Binding(get: { model.decimal }, set: { model.decimal = $0 }), placeholder: "Decimal", maxFractionDigits: 2)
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

        private func makeWindow(model: Model) -> NSWindow {
            _ = NSApplication.shared
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 320, height: 160), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: Content(model: model))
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
