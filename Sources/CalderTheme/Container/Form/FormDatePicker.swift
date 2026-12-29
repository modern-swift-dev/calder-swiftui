#if canImport(SwiftUI)
    #if !os(tvOS)
        import CalderStdLib
        import CalderSwiftUI
        import Foundation
        import SwiftUI

        /// A form field component that allows users to select a date and/or time.
        ///
        /// This view integrates a `DatePicker` within a `FormField` structure,
        /// providing options for different date picker modes, date ranges, and localization settings.
        public struct FormDatePicker: View {

            /// Defines the modes for the date picker, specifying what components (date, time, or both) are displayed.
            public enum Mode {
                /// Displays only the date components (day, month, year).
                case date
                /// Displays only the time components (hour, minute).
                case time
                /// Displays both date and time components.
                case dateAndTime

                /// The `DatePicker.Components` corresponding to the chosen mode.
                var components: DatePicker.Components {
                    switch self {
                        case .date:
                            [.date]
                        case .time:
                            [.hourAndMinute]
                        case .dateAndTime:
                            [.date, .hourAndMinute]
                    }
                }
            }

            /// The theme
            @Environment(\.theme) private var theme
            @Environment(\.dynamicTypeSize) private var dynamicTypeSize
            @Environment(\.horizontalSizeClass) private var horizontalSizeClass
            @State private var isRemeasuring = false
            private let nameText: LocalizableText

            /// The name or label for the date picker field.
            ///
            /// A name created from a `LocalizedStringResource` is resolved for the current locale.
            ///
            /// - Note: Deprecated because it resolves a `LocalizedStringResource` with the process locale, which can
            ///   differ from the locale the view renders in. Use ``nameResource``.
            @available(
                *,
                deprecated,
                message: "Resolves with the process locale, which can differ from the rendered text. Use nameResource: set its locale to the one you need and resolve it with String(localized:)."
            )
            public var name: String {
                nameText.resolved
            }

            /// The name as a localized string resource.
            ///
            /// Set its `locale` to the locale you need and resolve it with `String(localized:)`. A name created
            /// from a `String` resolves to that string unchanged in every locale.
            public var nameResource: LocalizedStringResource {
                nameText.resource
            }

            /// A boolean indicating if the field is mandatory.
            public let mandatory: Bool
            /// A binding to the `Date` value selected in the date picker.
            @Binding public var value: Date
            /// The mode of the date picker (date, time, or date and time).
            public let mode: Mode
            /// The minimum selectable date. If `nil`, `Date.distantPast` is used.
            public let min: Date?
            /// The maximum selectable date. If `nil`, `Date.distantFuture` is used.
            public let max: Date?
            /// The locale to use for formatting dates and times in the picker, or `nil` to follow the environment.
            public let locale: Locale?
            /// The time zone to use for date calculations in the picker, or `nil` to follow the environment.
            public let timeZone: TimeZone?
            /// The calendar to use for date calculations in the picker, or `nil` to follow the environment.
            public let calendar: Calendar?

            /// Initializes a new `FormDatePicker` view.
            ///
            /// - Parameters:
            ///   - name: The label text for the date picker, displayed unchanged. VoiceOver also reads it as the picker's label.
            ///   - mandatory: A boolean indicating if the field is required. Defaults to `false`.
            ///   - mode: The display mode for the date picker (date, time, or dateAndTime). Defaults to `.dateAndTime`.
            ///   - min: The earliest selectable date. Defaults to `nil` (no minimum).
            ///   - max: The latest selectable date. Defaults to `nil` (no maximum). When `max` is earlier
            ///     than the minimum, only the minimum date is selectable.
            ///   - locale: The locale to use for date formatting. Defaults to `nil`, which follows the environment.
            ///   - timeZone: The time zone for the date picker. Defaults to `nil`, which follows the environment.
            ///   - calendar: The calendar for the date picker. Defaults to `nil`, which follows the environment.
            ///   - value: A binding to the `Date` property that stores the selected date.
            public init(
                name: String,
                mandatory: Bool = false,
                mode: Mode = .dateAndTime,
                min: Date? = nil,
                max: Date? = nil,
                locale: Locale? = nil,
                timeZone: TimeZone? = nil,
                calendar: Calendar? = nil,
                value: Binding<Date>
            ) {
                self.init(
                    nameText: .verbatim(name),
                    mandatory: mandatory,
                    mode: mode,
                    min: min,
                    max: max,
                    locale: locale,
                    timeZone: timeZone,
                    calendar: calendar,
                    value: value
                )
            }

            /// Initializes a new `FormDatePicker` view with a localized name.
            ///
            /// SwiftUI looks up the name in its bundle and table using the environment's locale.
            ///
            /// - Parameters:
            ///   - name: The localized label for the date picker. VoiceOver also reads it as the picker's label.
            ///   - mandatory: A boolean indicating if the field is required. Defaults to `false`.
            ///   - mode: The display mode for the date picker (date, time, or dateAndTime). Defaults to `.dateAndTime`.
            ///   - min: The earliest selectable date. Defaults to `nil` (no minimum).
            ///   - max: The latest selectable date. Defaults to `nil` (no maximum). When `max` is earlier
            ///     than the minimum, only the minimum date is selectable.
            ///   - locale: The locale to use for date formatting. Defaults to `nil`, which follows the environment.
            ///   - timeZone: The time zone for the date picker. Defaults to `nil`, which follows the environment.
            ///   - calendar: The calendar for the date picker. Defaults to `nil`, which follows the environment.
            ///   - value: A binding to the `Date` property that stores the selected date.
            public init(
                name: LocalizedStringResource,
                mandatory: Bool = false,
                mode: Mode = .dateAndTime,
                min: Date? = nil,
                max: Date? = nil,
                locale: Locale? = nil,
                timeZone: TimeZone? = nil,
                calendar: Calendar? = nil,
                value: Binding<Date>
            ) {
                self.init(
                    nameText: .localized(name),
                    mandatory: mandatory,
                    mode: mode,
                    min: min,
                    max: max,
                    locale: locale,
                    timeZone: timeZone,
                    calendar: calendar,
                    value: value
                )
            }

            private init(
                nameText: LocalizableText,
                mandatory: Bool,
                mode: Mode,
                min: Date?,
                max: Date?,
                locale: Locale?,
                timeZone: TimeZone?,
                calendar: Calendar?,
                value: Binding<Date>
            ) {
                self.nameText = nameText
                self.mandatory = mandatory
                self.min = min
                self.max = max
                self.locale = locale
                self.timeZone = timeZone
                self.calendar = calendar
                _value = value
                self.mode = mode
            }

            /// The dates the picker allows, collapsed to the minimum when the maximum is earlier.
            var selectableRange: ClosedRange<Date> {
                let lowerBound = min ?? Date.distantPast
                return lowerBound ... Swift.max(lowerBound, max ?? Date.distantFuture)
            }

            #if os(iOS) || os(visionOS)
                /// The text size of the picker while it is measured again. It only has to differ from the actual one.
                ///
                /// SwiftUI measures a new compact picker while it still holds the current date, and keeps that width,
                /// with blank space before the buttons, until the width of the picker's text changes. Switching to
                /// this size and back makes SwiftUI measure it again, in the same layout pass. On regular width the
                /// buttons are at the trailing edge anyway.
                private var temporaryTypeSize: DynamicTypeSize {
                    dynamicTypeSize == .large ? .medium : .large
                }
            #endif

            /// A ``FormFieldResponsive`` row holding the date picker: the name sits above the picker in a compact
            /// horizontal size class and beside it otherwise. The picker uses the compact style, except on watchOS.
            public var body: some View {
                // On compact width the name sits above the picker, so a long date can't squeeze it into mid-word breaks.
                FormFieldResponsive(
                    nameText: nameText,
                    mandatory: mandatory,
                    accessory: nil
                ) { _ in
                    // The row name is the picker's hidden label, so VoiceOver announces it.
                    DatePicker(
                        selection: $value,
                        in: selectableRange,
                        displayedComponents: mode.components
                    ) {
                        nameText.text
                    }
                    #if !os(watchOS)
                    .datePickerStyle(.compact)
                    #endif
                    .labelsHidden()
                    .transformEnvironment(\.locale) { $0 = locale ?? $0 }
                    .transformEnvironment(\.timeZone) { $0 = timeZone ?? $0 }
                    .transformEnvironment(\.calendar) { $0 = calendar ?? $0 }
                    #if os(iOS) || os(visionOS)
                        .dynamicTypeSize(isRemeasuring ? temporaryTypeSize : dynamicTypeSize)
                        .onChange(of: horizontalSizeClass, initial: true) { isRemeasuring = horizontalSizeClass == .compact }
                        .onChange(of: isRemeasuring) { isRemeasuring = false }
                    #endif
                }
            }
        }

    #endif

#endif

#if !os(tvOS)
    import CalderStdLib
    import Foundation
    import SwiftUI

    #if DEBUG
        import SnapshotPreviews

        @MainActor enum FormDatePickerPreviews: PreviewProvider, SnapshotProvider {
            static let defaultLayout: PreviewSnapshotLayout = .device
            private static let calendar = Calendar(identifier: .gregorian)

            static var snapshots: [PreviewSnapshot] {
                PreviewSnapshot("Date & Time") { Content(name: "Date & Time", mode: .dateAndTime) }
                PreviewSnapshot("Time Only") { Content(name: "Time", mode: .time) }
                PreviewSnapshot("Date Only") { Content(name: "Date", mode: .date) }
            }

            private struct Content: View {
                let name: String
                let mode: FormDatePicker.Mode

                var body: some View {
                    NavigationStack {
                        List {
                            Section {
                                FormDatePicker(
                                    name: name,
                                    mode: mode,
                                    locale: .en,
                                    timeZone: TimeZone(secondsFromGMT: 0) ?? .current,
                                    calendar: FormDatePickerPreviews.calendar,
                                    value: .constant(.distantPast)
                                )
                            }
                        }
                        #if !os(macOS) && !os(watchOS)
                        .listStyle(.grouped)
                            #if !os(tvOS)
                                .navigationBarTitleDisplayMode(.inline)
                            #endif
                        #endif
                    }
                }
            }
        }
    #endif
#endif
