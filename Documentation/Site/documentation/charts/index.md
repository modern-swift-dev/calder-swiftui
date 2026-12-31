---
title: "Draw charts"
description: "Show bars, lines, shares, timelines, and progress without building each chart from marks."
group: Guides
order: 7
---

# Draw charts

Calder has five charts that you fill with data points. They are drawn with Swift Charts. Use Swift Charts itself when you need another shape or your own marks.

| Chart | Shows |
| --- | --- |
| `VerticalBarChart` | A value for each category |
| `HorizontalBarChart` | The same, with more room for long names |
| `LineChart` | A value over time |
| `ParetoChart` | Categories from the largest to the smallest, and their cumulative share |
| `LaneChart` | Tasks with a start and an end |

Each chart describes its data to VoiceOver and Audio Graphs.

## Compare categories

```swift
import CalderTheme
import SwiftUI

struct OrdersPerDay: View {
    @State private var selectedDay: String?

    var body: some View {
        VerticalBarChart(
            title: "Orders",
            xAxisLabel: "Day",
            leftYAxisTitle: "Orders",
            points: [
                .init(name: "Mon", value: 12),
                .init(name: "Tue", value: 18),
                .init(name: "Wed", value: 9)
            ],
            selection: $selectedDay
        )
        .frame(height: 240)
    }
}
```

![A vertical bar chart in light and dark mode, with six colored bars, their values, and a legend](vertical-bars.png)

Points with the same name are stacked in one bar. With a `selection`, people can select a bar, and the others are dimmed. Leave it out for a chart that only shows data.

`HorizontalBarChart` takes the same data, but has no `title`:

![A horizontal bar chart in light and dark mode, with the name of each category above its bar](horizontal-bars.png)

## Show a value over time

```swift
struct TemperatureChart: View {
    let start = Date.now

    var body: some View {
        LineChart(
            title: "Temperature",
            xAxisLabel: "Hour",
            leftYAxisTitle: "°C",
            points: [12, 15, 19, 17].enumerated().map { hour, value in
                .init(
                    date: start.addingTimeInterval(Double(hour) * 3600),
                    value: value
                )
            }
        )
        .frame(height: 240)
    }
}
```

![A line chart in light and dark mode, with a red line and a square for each point](line.png)

`LineChart` can have a `selection` too. It holds a date, and the chart draws a line there.

## Find the largest causes

A Pareto chart sorts the categories for you and adds the line of the cumulative share. Points with the same name are added up, and a negative value counts as zero.

```swift
struct DowntimeChart: View {
    var body: some View {
        ParetoChart(
            title: "Downtime",
            xAxisLabel: "Reason",
            leftYAxisTitle: "Occurrences",
            rightYAxisTitle: "Cumulative (%)",
            points: [
                .init(name: "Maintenance", value: 122),
                .init(name: "Equipment", value: 330),
                .init(name: "Changeover", value: 30)
            ]
        )
        .frame(height: 320)
    }
}
```

![A Pareto chart in light and dark mode, with bars from the largest to the smallest and a red line that rises to 100 percent](pareto.png)

## Show a plan

```swift
struct ProjectPlan: View {
    let start = Date.now

    var body: some View {
        LaneChart(data: [
            .init(
                name: "Design",
                start: start,
                end: start.addingTimeInterval(7200)
            ),
            .init(
                name: "Build",
                start: start.addingTimeInterval(7200),
                end: start.addingTimeInterval(18000)
            )
        ])
        .frame(height: 200)
    }
}
```

![A lane chart in light and dark mode, with six tasks that follow each other from top to bottom](lanes.png)

Tasks with the same name share a lane. A long plan opens at its start and scrolls.

## Replace the message for no data

A chart without data shows "No data". Pass an `emptyState` to say more:

```swift
let chart = LaneChart(data: [], emptyState: .empty("Nothing is planned yet"))
```

## Show progress

```swift
struct ShippingProgress: View {
    var body: some View {
        VStack {
            PercentBar(value: 18, total: 24, text: "orders shipped")
            PercentageCircle(percent: 0.75, radius: 40)
            PercentView(value: 0.75, radius: 40)
        }
    }
}
```

`PercentBar` counts items:

![A bar in light and dark mode, with 1 / 6 values on the left and 16.67% on the right](percent-bar.png)

`PercentageCircle` is a ring with the percentage in it:

![A ring in light and dark mode, one quarter blue, with 25% in the center](percent-circle.png)

`PercentView` is a filled circle without text:

![Five circles in light and dark mode, filled from 0 to 100 percent](percent-view.png)

`percent` and `value` go from 0 to 1. In `PercentView`, `radius` is the width of the whole circle, so it is half as wide as a `PercentageCircle` with the same number.

## Colors

`PercentBar`, `PercentageCircle`, and `PercentView` use the `primary` color of the [theme](/docs/calder-swiftui/documentation/getting-started/#define-your-theme).

In charts, the axes, the labels, and the lines of `LineChart` and `ParetoChart` use the theme. The bars do not: each category needs a color of its own, so they have the colors of Swift Charts.
