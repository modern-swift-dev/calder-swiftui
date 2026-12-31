# Behavior changes and migration

Adapt code to changed component behavior, and move to renamed declarations.

## Overview

The [changelog](https://github.com/modern-swift-dev/calder-swiftui/blob/main/CHANGELOG.md) lists
the changes in each release across all Calder modules. <doc:PaginatedLists> and <doc:Barcodes>
describe the current behavior of paginated lists and barcode views, including changes to data
source counts, next-page failures, multi-selection limits, and scanner state.

### Paginated lists

`PaginatedList.DataSource` keeps loaded items visible while it reloads, so its `state` stays
`.displaying` during a refresh instead of becoming `.loading`. A failed refresh keeps the items,
count, and page and sets `refreshError` instead of clearing the list; show that error yourself,
for example in an alert. A failed first load with no loaded items sets `state` to `.error` with
the error's `localizedDescription`, so ``GenericStateView`` shows the message.

When `configureAndLoad(firstPageLoader:nextPageLoader:)` fails or is cancelled while items are
displayed, `next()` continues with the loader those items came from. Previously it passed the old
page to the new next-page loader. The new loader takes over once the new first page is loaded.

`configureAndLoad(firstPageLoader:nextPageLoader:)` always loads the first page. In a view's `task`,
which runs again when someone navigates back to the view, that discards the pages already loaded.
Call `configureAndLoadIfNeeded(firstPageLoader:nextPageLoader:)` there instead to keep them.

The data source's state is `.empty` only when no items are loaded and no next page remains. When
the loaded items are empty but the server has more pages, the state is `.displaying`, so the list
shows its loading row and requests the next page.

A next page created with `Results(results:)` keeps the data source's `count` instead of replacing the
server's total with the size of that page. `DataSource.init(items:)` merges items with a repeated ID,
as `replaceAll(values:)` does, and both count such items once.

`PaginatedList.Selection` writes to its selection binding when the data source's items change:
selected items removed from the data source are deselected, and the remaining selected items take
their newly loaded values. After a reload, a selected item that isn't in the first page stays
selected while the list has more pages, and is deselected once the last page is loaded without it.
Previously a reload deselected every item missing from the first page. The selection can therefore
contain items that aren't loaded at the moment, which still count towards `multi(max:)`. To clear it
on a refresh, empty the binding yourself.

``PaginatedList`` is a caseless enum rather than a class. Code that created a `PaginatedList()`
instance or subclassed it no longer compiles; refer to the nested types, such as
`PaginatedList.DataSource`, directly.

The synchronous `reload()` of `PaginatedList.DataSource` returns the `Task` that performs the
reload. Await `reload().value` to wait for it, or call `cancel()` on it to cancel the reload.

A data source created with `init(items:)` keeps its items when it reloads: `reload()` and `load()`
do nothing until you call `configureAndLoad(firstPageLoader:nextPageLoader:)`. Previously a reload
brought back the items passed to the initializer, undoing later edits such as `replaceAll(values:)`.
To reset an in-memory source, call `replaceAll(values:)` with the items you want.

Paginated list items no longer need to be `Codable`: the data source and lists require only
`Identifiable` and `Sendable`. `PaginatedList.Results` is `Codable` when its items are, so existing
decoding code is unchanged.

`PaginatedList.Grouped` sorts its sections with `localizedStandardCompare(_:)`, as the Finder sorts
file names, instead of comparing the grouping keys code point by code point. Lowercase and accented
keys sort with their letters, and numbers in keys sort by value. To choose another order, pass a
`sectionOrder` comparator, such as
`String.StandardComparator(.localizedStandard, order: .reverse)`.

### Default colors

The default `success` and `error` colors of ``ThemeDefinition`` are darker, and the dark variants of
`primary`, `secondary`, and `info` are slightly darker, so the white text over them has a contrast
ratio of at least 4.5. With Increase Contrast on in the light appearance, these five colors darken
further, to a ratio of at least 7. Themes that set these colors aren't affected. Review screenshots, and set the
previous colors in your theme definition to keep them:

```swift
import CalderTheme
import SwiftUI

var definition = ThemeDefinition()
definition.success = ThemeColor(lighten: "#4E9A53", ratio: 0.1)
definition.error = ThemeColor(darken: "#EB5757", ratio: 0.1)
definition.primary = ThemeColor(lighten: "#066CDB", ratio: 0.1)
definition.secondary = ThemeColor(lighten: "#615AE4", ratio: 0.1)
definition.info = ThemeColor(lighten: "#066CDB", ratio: 0.15)
```

On macOS, `background2`, `background3`, and `textField` are distinct from `background1`, because
`Color.secondarySystemBackground` and `Color.tertiarySystemBackground` no longer have the window's
color. Tiles, tracks, and fields that use them are now visible against the background. To keep the
previous colors:

<!-- not compiled: it uses AppKit, and the samples are compiled for iOS -->

```swift
definition.background2 = ThemeColor(light: Color(nsColor: .controlBackgroundColor))
definition.background3 = ThemeColor(light: Color(nsColor: .textBackgroundColor))
definition.textField = ThemeColor(light: Color(nsColor: .textBackgroundColor))
```

The colors of ``SwiftUICore/EnvironmentValues/darkTheme`` and ``SwiftUICore/EnvironmentValues/lightTheme`` keep their
appearance. Colors that adapt to the color scheme, such as the default `background1` and `text1`, used to follow
the view's color scheme. If you set `.environment(\.colorScheme, .dark)` only to work around that, you can remove it.

### Buttons and toggles

On tvOS, ``ThemedButtonStyle`` and ``BarButtonStyle`` draw a ring in the theme's `text1` color around the
focused button. On visionOS, they have the system's hover effect. This includes ``SegmentedControl`` and
``FormButton``. Leave some space around the buttons on tvOS, because the ring extends 10 points beyond them, and remove focus
effects that you added yourself.

In dark mode, the secondary, tertiary, and link variants of ``ThemedButtonStyle`` lighten ``ThemeDefinition/primary``
or ``ThemeDefinition/error`` for their text and outline until it has a contrast ratio of at least 4.5 with
``ThemeDefinition/background3``, or 7 with Increase Contrast. On iOS, that color is lighter in a sheet or popover, so the text
is too. A color that is already light enough is used as it is.
Their gradient gets lighter towards the bottom instead of darker. To choose the color yourself, pass it as the
variant's `custom` style, for example `.tertiary(custom: theme.primary)`.

``ThemedToggleButtonStyle`` draws an outline in the theme's `text3` color around toggles that are off, except in the
tertiary and link variants, which have neither an outline nor a fill. If you added your own border to make these toggles visible in light mode, remove
it. A toggle created with `Toggle(sources:isOn:)` whose values are mixed shows a minus sign in
``CheckboxToggleButtonStyle`` and ``RadioButtonToggleButtonStyle``, and a dashed outline in ``ThemedToggleButtonStyle``.

``ThemedButtonStyle`` and ``BarButtonStyle`` draw a button with the `.destructive` role in the theme's
``ThemeDefinition/error`` color. They used to ignore the role. A themed variant with a `custom` style and the pill
variant keep their colors. If you want a button to keep its normal colors, leave out the role or pass a `custom` style.

### Forms and inputs

`FormDatePicker` now lays out like ``FormFieldResponsive``: in a compact horizontal size class (iPhone portrait) the name is shown above the picker rather than beside it, so the compact picker's reserved width can no longer squeeze the name into mid-word line breaks. In a regular size class the name and picker stay side by side. Review screenshots of date rows on iPhone (#190).

`FormDatePicker` takes its locale, calendar, and time zone from the environment, as `DatePicker` does, so its dates
are in the same language as its name. It used to take them from the process. Pass `locale: .current`,
`timeZone: .current`, or `calendar: .current` to keep that. Its `locale`, `timeZone`, and `calendar` properties are
now optional, and `nil` when you don't pass a value.

At accessibility text sizes, ``FormField`` and ``FormSwitch`` put the name above the content, and ``FormHeader``
shows its whole title on several lines. Smaller text sizes keep the previous layout.

`InputPassword` hides its text by default. Pass `isSecuredEntry: false` to start with the
password revealed.

The `focused` property of `InputText` and `InputPassword` is deprecated, because setting it on the view a parent
creates never moved the focus. Declare a `@FocusState` property in the parent view and apply `focused(_:)` to the
input:

```swift
struct NameField: View {
    @State private var name = ""
    @FocusState private var isNameFocused: Bool

    var body: some View {
        InputText(text: $name, placeholder: "Name", invalid: name.isEmpty)
            .focused($isNameFocused)
            .onAppear { isNameFocused = true }
    }
}
```

A sign-up form that applies `.textContentType(.newPassword)` to `InputPassword` should pass
`contentType: .newPassword` to its initializer instead: the modifier doesn't apply while the password is
visible. In a `Form` or `List`, only the eye button changes the visibility, no longer the whole row. The
button uses the borderless style, so it has no bezel on macOS.

Invalid `InputText`, `InputPassword`, `TextView`, and `AttributedTextView` inputs draw their error border even
when `displayTextViewBorder` is `false`, and VoiceOver reads the invalid message as the input's hint. The message
and the hint appear only while `invalid` is `true`, so you can pass `invalidMessage` unconditionally. Code that
passed a message without `invalid: true` to show it all the time needs to display that text itself.

`AttributedTextView` draws its border at rest, as `TextView` does. It used to draw one only when it was focused or
invalid. Pass `displayTextViewBorder: false` to hide it.

`TextView` and `AttributedTextView` give VoiceOver their placeholder as the editor's label and their
invalid message as its hint, as `InputText` does, instead of reading the placeholder only while it is
visible and the invalid message as separate text.

The `leftAccessory` image of `InputText` and `InputPassword` is hidden from VoiceOver, because it is
decorative. `ToolbarButton` buttons built from an icon or a symbol read nothing useful to VoiceOver unless you
use the new initializers that take an `accessibilityLabel`. ``BarcodeGeneratorView`` labels its image
"Barcode", and ``GenericStateView`` hides its icons.

`FormSwitch` and `FormDatePicker` use their row name as the control's hidden label, so VoiceOver
announces the name with the control.

Optional numeric inputs update their displayed text when the bound value changes, including
clearing it when the value becomes `nil`. Display formatting does not round or truncate the
source binding.

`InputNumber`'s `maxIntegerDigits` limits typing only. A bound value with more digits is displayed in
full and round-trips unchanged; typing a longer number is still rejected, and deleting its digits one at a
time is accepted.

`TextView` and `AttributedTextView` treat a negative `maxLength` as 0 instead of trapping. They cut text
that is already longer than `maxLength` when the view appears or when the limit is lowered. While editing,
they shorten the inserted text instead of the end of the text. Text that is being composed, for example in
Chinese, Japanese, or Korean, isn't cut until it's committed, so the bound text and the character counter can
exceed the limit for a moment.

`AttributedTextView` shows the same character counter as `TextView` below the editor when `maxLength` is
set, so views that set a limit grow by one caption line.

`CheckboxToggleButtonStyle` and `RadioButtonToggleButtonStyle` apply their `style` to the label, which
previously always used the medium (body) font. The `applyCheckboxToggleStyle` and
`applyRadioButtonToggleStyle` modifiers now default to `.medium` instead of `.large`, so default labels,
including those in ``CheckboxGroup`` and ``RadioButtonGroup``, keep their previous size. The checkbox and
radio icons always followed `style`, so with the new default they are one text size larger. Code that passes
`style: .large` or `.small` explicitly now gets that size for the label too, instead of the body font.

Numeric inputs accept a minus sign as an intermediate editing state, allowing negative
numbers to be typed from an empty field. The sign alone represents an absent numeric value.
Decimal inputs also accept a separator typed first, as in ".5".

When the binding stores another value than the one typed, for example because its setter clamps it, the
field shows the stored value. Text that is only the start of a number, such as a lone minus sign, stays
while the field is being edited. When the field loses focus, its text is reformatted from the stored value,
so "1.50" becomes "1.5".

The `Double` binding variant of `InputNumber` parses input with the decimal separator of the
environment's locale, so "12,5" in French and "12.5" in English both store `12.5`. The field
rejects text that isn't a number in that locale instead of storing `0`. The field
displays the bound value, including `0`, in the same locale without grouping separators or
exponent notation.
To keep showing the placeholder for a bound `0`, where `0` means no amount has been entered,
pass `zeroDisplay: .placeholder`.

`InputDecimal` parses and displays numbers in the environment's locale in the same way. It used to read
every comma as a decimal separator and to display every number with a point: in `en_US`, "1,234" stored
`1.234`, and in `fr_FR` a bound `12.5` was displayed as "12.5". "1,234" now stores `1234` in `en_US`, and
`12.5` is displayed as "12,5" in `fr_FR`. To keep the point as the separator in every locale, apply
`.environment(\.locale, Locale(identifier: "en_US_POSIX"))` to the field; its localized
placeholder and message then use that locale too.

Both fields accept a number with the grouping separators of the environment's locale and remove them, accept
the Arabic decimal separator (U+066B), and reformat their text when the environment's locale changes.

The `Double` variant of `InputNumber` shows the `.numbersAndPunctuation` keyboard by default, because
`.decimalPad` has no minus key and the field accepts negative numbers. Pass `keyboardType: .decimalPad`
to keep the previous keyboard. The field accepts the decimal separator shown by the device's keyboard
in addition to the environment locale's, so typed input isn't rejected when the two differ, and it
accepts the Unicode minus sign (U+2212) used by locales such as Swedish.

Out-of-range configurations are clamped instead of trapping: `InputNumber` limits integer digits
to `1...18` so accepted numbers always fit in `Int64`, `InputDecimal` treats a negative fraction
digit limit as `0`, and `FormDatePicker` allows only its minimum date when the maximum is earlier.

### Rows and state views

The accessory image of a ``ListRow`` built from view builders and of ``FormFieldResponsive`` is no longer mirrored
in right-to-left layouts, as in ``Tile``. A checkmark or a question mark used to be drawn reversed. An accessory
that should follow the layout direction needs a directional symbol: replace `chevron.right` with
`chevron.forward`, or `.chevronRight` with `.chevronForward`. VoiceOver doesn't read the accessory, because it is
decorative: put information that matters in the row's content or detail.

``ListRow`` no longer sets the accessibility identifiers `list-row-header`, `list-row-body`,
`list-row-detail-view`, and `list-row-accessory-view`, which replaced the ones you set inside the row. UI tests that
look for them need identifiers of your own, set on the content, header, or detail. A row created with a `title` is
one accessibility element, so UI tests find it by its combined label, such as "Title, Subtitle, Detail".

``GenericStateView`` gives VoiceOver a localized name, such as "Empty" or "Error", when a state has no message.

The `.custom` variant of ``MessageBox`` draws its `background`, which used to be ignored in favour of the regular
material. Review custom message boxes, and pass `Material.regular` to keep their previous appearance.

A ``FramedIcon`` without a `size` and the icon of a ``ListRow`` created with a `title` grow with Dynamic Type. They
keep their size at the default text size. Pass `size: 40` to keep a framed icon at 40 points at every text size.
A `background` passed to ``FramedIcon`` is drawn at full opacity instead of half: pass `color.opacity(0.5)` to keep
the previous look. The default background is unchanged.

A `Spacer` in ``WrappingHStackLayout`` takes the width left over in its row instead of a row of its own. If you used
one to start a new row, put the views in separate stacks instead.

### Charts

Charts accept localized titles and axis labels in the same way as other components; category
names stay `String` values. Bar annotations, ``PercentBar`` counts, ``PercentageCircle``, and the
Pareto percentage axis are formatted for the environment's locale. ``PercentBar`` combines its
counts and suffix with a catalog string, so translations can reorder them.

Charts draw their axis labels next to the axes. Earlier versions gave the X-axis labels, and both labels
of ``HorizontalBarChart``, to VoiceOver only. An empty label isn't drawn and takes no space.

Bar and Pareto charts adapt their labels to the space available. Category names below the bars are drawn
on one line, with one word per line, or turned by 90 degrees, in a smaller size when needed. Names with
more than 24 characters can lose their middle when they are turned. The values above the bars are left out when they would overlap.
Names of horizontal bars are above the bars, or beside them when the rows are low. Text in these charts
grows up to the `xxLarge` text size. The legend is left out at accessibility text sizes, and with more
than seven categories because its colors repeat. VoiceOver reads every name and value in all cases.

``LaneChart`` shows a plan whole when it is at most 24 times as long as its median task. It shows a range of
that length of a longer plan, which scrolls horizontally.

``LineChart`` draws a marker on each point only when its points are at least as far apart as the size of a
marker.

Percentages in charts and in ``PercentBar``, ``PercentView``, and ``PercentageCircle`` have at most two
fraction digits, both on screen and in VoiceOver. A value that isn't finite counts as zero. The `radius`
of ``PercentView`` is the width and height of the view, while ``PercentageCircle`` takes a true radius.

Charts support Audio Graphs. ``VerticalBarChart``, ``HorizontalBarChart``, ``LineChart``, and
``ParetoChart`` describe their axes and values to VoiceOver with localized titles and
locale-formatted values.

VoiceOver reads each bar once, with its name and value, each Pareto category with its value and
cumulative percentage, such as "330, 45.45%", and each line chart point with its date and value. Points
that share a name or a date are read together, with each value. In a line chart with more than about ten
points, Swift Charts reads ranges of neighboring points instead; the Audio Graph has every point.

Charts without data points show an empty state instead of empty axes. By default it is
`GenericState.empty` with a localized "No data" message; pass `emptyState:` to show another
``GenericState``, or `.displaying` to keep drawing the empty axes. The time axis of an empty
``LineChart`` shows the current day.

To let people select from a chart, pass a `selection` binding: the selected category for
``VerticalBarChart`` and ``HorizontalBarChart``, or the selected date for ``LineChart``. Setting the
binding highlights the selection. A category that isn't in the data, or a date outside the range of the
points, counts as no selection and stays in the binding. Charts without a binding are drawn as before.

Create Pareto chart categories with ``ParetoChart/RawDataPoint/init(name:value:)`` and pass
them to the chart initializer. The chart merges points that share a name into one category with
the sum of their values, plots categories in descending order of value, keeping the input order for
ties, and clamps negative values to zero. ``VerticalBarChart`` stacks points that share a name.

Vertical bar and Pareto charts support all-zero data with a zero axis mark. Their
value axis maximum rounds the highest bar up to the next multiple of its own order of
magnitude, so `7` stays `7`, `15` becomes `20`, and `330` becomes `400`.
``VerticalBarChart`` plots negative values below zero: its axis starts at the lowest bar
rounded down in the same way, such as `-50` for `-42`. Axis marks are evenly spaced and include zero.
When the range doesn't divide into the requested number of intervals, the spacing is rounded down to
1, 2, or 5 times a power of ten, so there can be more marks. Tick counts below one use one interval. Pareto
percentages remain finite when all category values are zero.

### Markdown

``MarkdownView`` scales all of its text with Dynamic Type. Headings, inline code, code blocks, and
block quotes previously used fixed point sizes; they now size relative to the body text, so they are
unchanged at the default text size and grow with the user's text size setting.

### Barcodes

`rect(in:)` and `path(for:)` on `AVMetadataMachineReadableCodeObject` come only from CalderUIKit, so
files that import both modules can call them. If the compiler no longer finds them, add
`import CalderUIKit`.

The scanner's unavailable and camera-access-denied messages and Open Settings button, and
``BarcodeGeneratorView``'s "Unable to generate barcode" message, come from the CalderTheme string
catalog and use the environment's locale. Their English text is unchanged.

``BarcodeGeneratorView`` scales its code to fill the space it's given instead of drawing it at a fixed
size. Give it a frame to set the size of the code. Barcodes wider than the screen are no longer cut off.

`BarcodeScanner` stays paused after a scan until its `result` is reset to `nil`, also when it leaves the
screen and comes back. If you use `BarcodeScannerViewController` directly and scan again after returning
from another screen, call `start()`, for example in `viewWillAppear(_:)`: the controller no longer resumes
by itself after it has called its `callback`.

While the system interrupts the camera, for example because several apps are on an iPad's screen, the
scanner covers the preview with a message until the camera comes back.

`BarcodeSelector` and `BarcodeSelectorViewController` ask for camera access when it's undetermined. If
your app asks before it shows the selector, nothing changes. After `stop()`, the view controller stays
stopped until `start()`, also when it leaves the screen and comes back.

`BarcodeScanner` has a `torch` binding, off by default, that turns the torch on or off while the
camera runs; a device without a torch ignores it. Existing scanners behave as before.

`BarcodeScanner` also has a `zoomFactor` binding. The default, `1`, is no zoom. Pinching the preview
changes the zoom and writes the factor to the binding, clamped to the range the camera supports.

`BarcodeScanner` also has a continuous mode: create it with `onScan` and a `cooldown` to receive
every code instead of one `result`. Single-result scanning is unchanged and still the default.

`BarcodeScanner` and `BarcodeScannerViewController` play a haptic and post a VoiceOver announcement of
the code ("Scanned ...") each time they read a code. Both are on by default; pass `hapticFeedback: false` or
`announcesScans: false` to `BarcodeScanner`, or set `providesHapticFeedback` or `announcesScannedCode` to
`false` in the `BarcodeScannerView.Model`, to turn them off.

### Translations

CalderTheme's string catalog has French (`fr`) and Spanish (`es`) text for every built-in string, such as
the severity announced by ``MessageBox``, the barcode scanner messages, the password reveal button labels,
the "No data" chart message, and the paginated list's retry row. They appear when the environment's locale
is French or Spanish. Apps that rely on the English text under those locales now see the translation;
other languages still fall back to English.

The character counter of `TextView` and `AttributedTextView` uses the singular when `maxLength` is 1,
such as "0 / 1 character", and `BarcodeScanner` announces a scanned code in the environment's locale
instead of the process's.

### Localized text properties

The `String` properties that return text created from a `LocalizedStringResource` resolve it with the
process locale, so they can differ from the text a view renders under `.environment(\.locale, ...)`. They
are deprecated and have `LocalizedStringResource` replacements. Set the resource's `locale` to the one you
need and resolve it with `String(localized:)`:

```swift
let button = FormButton(text: LocalizedStringResource("form.apply")) {}
var resource = button.textResource
resource.locale = Locale(identifier: "fr")
let text = String(localized: resource)
```

A resource created from a `String` resolves to that string unchanged in every locale. Rendering is
unchanged.

| Deprecated property | Replacement |
| --- | --- |
| `FormButton.text`, `StatusPill.text` | `textResource` |
| `FormField.name`, `FormFieldResponsive.name`, `FormSwitch.name`, `FormDatePicker.name` | `nameResource` |
| `FormHeader.title`, `ToolbarTitle.title`, `SegmentedControl.Item.title`, `MessageBox.title` | `titleResource` |
| `MessageBox.message` | `messageResource` |
| `InputText.placeholder`, `InputPassword.placeholder` | `placeholderResource` |
| `InputText.invalidMessage`, `InputPassword.invalidMessage` | `invalidMessageResource` |
| `ListRowBody.title` | `titleResource` |
| `ListRowBody.subtitle` | `subtitleResource` |
| `ListRowBody.caption` | `captionResource` |
| `CheckboxGroup.Item.text`, `RadioButtonGroup.Item.text`, `PercentBar.text` | `textResource` |
| `LineChart.title`, `VerticalBarChart.title`, `ParetoChart.title` | `titleResource` |
| `LineChart.xAxisLabel`, `VerticalBarChart.xAxisLabel`, `HorizontalBarChart.xAxisLabel`, `ParetoChart.xAxisLabel` | `xAxisLabelResource` |
| `LineChart.yAxisTitle`, `VerticalBarChart.yAxisTitle`, `HorizontalBarChart.yAxisTitle` | `yAxisTitleResource` |
| `ParetoChart.leftYAxisTitle` | `leftYAxisTitleResource` |
| `ParetoChart.rightYAxisTitle` | `rightYAxisTitleResource` |

### Migrating to the new names

Misspelled names were corrected. The old names remain as deprecated type aliases, so existing
code keeps compiling with a deprecation warning and an Xcode fix-it. The deprecated names will be
removed in the next major version.

| Deprecated name | Replacement |
| --- | --- |
| `AdaptativeStack` | `AdaptiveStack` |
| `BarcodeSelectoViewController` | `BarcodeSelectorViewController` |
| `BarcodeSelectoViewControllerDelegate` | `BarcodeSelectorViewControllerDelegate` |
