#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct FormDatePickerEnvironmentTests {
        private static let buddhist = Calendar(identifier: .buddhist)
        private static let hebrew = Calendar(identifier: .hebrew)
        /// Far from the time zones tests usually run in.
        private static let auckland = TimeZone(identifier: "Pacific/Auckland") ?? .gmt

        private func withDatePicker(_ field: FormDatePicker, _ body: (UIDatePicker) -> Void) throws {
            let view = field
                .environment(\.locale, Locale(identifier: "fr_FR"))
                .environment(\.calendar, Self.buddhist)
                .environment(\.timeZone, Self.auckland)
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 300))
            window.rootViewController = UIHostingController(rootView: view)
            window.isHidden = false
            window.layoutIfNeeded()
            defer { window.isHidden = true }
            try body(#require(datePicker(in: window)))
        }

        @Test func `the picker follows the locale, calendar and time zone of the environment`() throws {
            for field in [FormDatePicker(name: String("Date"), value: .constant(.now)), FormDatePicker(name: LocalizedStringResource("Date"), value: .constant(.now))] {
                try withDatePicker(field) { picker in
                    #expect(picker.locale?.identifier == "fr_FR")
                    #expect(picker.calendar.identifier == .buddhist)
                    #expect(picker.timeZone == Self.auckland)
                }
            }
        }

        @Test func `the locale, calendar and time zone passed to the picker take precedence`() throws {
            let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
            let field = FormDatePicker(name: "Date", locale: Locale(identifier: "es_ES"), timeZone: tokyo, calendar: Self.hebrew, value: .constant(.now))

            try withDatePicker(field) { picker in
                #expect(picker.locale?.identifier == "es_ES")
                #expect(picker.calendar.identifier == .hebrew)
                #expect(picker.timeZone == tokyo)
            }
        }

        private func datePicker(in view: UIView) -> UIDatePicker? {
            (view as? UIDatePicker) ?? view.subviews.lazy.compactMap { datePicker(in: $0) }.first
        }
    }
#endif
