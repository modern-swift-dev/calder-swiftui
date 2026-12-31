---
title: "Use the string, date, and number helpers"
description: "Shorten strings, look elements up by key, shift dates, and keep a value in a range."
group: Guides
order: 15
---

# Use the string, date, and number helpers

`CalderStdLib` holds the small extensions that Calder itself uses. It has no user interface.

```swift
import CalderStdLib
import Foundation

struct Member {
    let id: Int
    let name: String
}

func summarize(_ members: [Member]) {
    // At most 12 characters. A shorter name is returned whole.
    let shortNames = members.map { $0.name.substr(len: 12) }

    // Look members up by ID. The last duplicate wins.
    let byID = members.hashMap { ($0.id, $0) }

    // Calendar-aware date arithmetic.
    let nextWeek = Date.now.plusDay(7)

    // Keep a value inside a range.
    let progress = (0.0 ... 1.0).clampedValue(1.4) // 1.0

    print(shortNames, byID.count, nextWeek, progress)
}
```

| Helper | Result |
| --- | --- |
| `substr(start:len:)` | Part of a string, counted in characters. A range past the end gives what is left |
| `hashMap(predicate:)` | A dictionary from an array |
| `plusDay(_:calendar:)`, `plusHour(_:calendar:)` | A later date, or an earlier one for a negative number |
| `clampedValue(_:)` | The closest value in a closed range |
| `degreesToRadians`, `radiansToDegrees` | A converted angle |
| `String.lorem(_:)` | Placeholder text of a given length, for previews |

The [CalderStdLib reference](/docs/calder-swiftui/api/calder-stdlib/documentation/calderstdlib/) lists the others.
