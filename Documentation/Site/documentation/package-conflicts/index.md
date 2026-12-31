---
title: "Packages that can't be combined with Calder"
description: "Why dependencies could not be resolved with swift-snapshot-testing or swift-markdown-ui, and what to do."
group: Reference
order: 2
---

# Packages that can't be combined with Calder

An app or package that uses Calder can't also depend on one of these packages:

- `pointfreeco/swift-snapshot-testing`
- `gonzalezreal/swift-markdown-ui`

This is also true when you use only `CalderStdLib` or `CalderUIKit`, or when you need the original only in a test target.

## The error

Swift Package Manager stops with a message like this one:

```text
error: Dependencies could not be resolved because root depends on 'calder-swiftui' 2.0.0..<3.0.0 and root depends on 'swift-snapshot-testing' 1.17.0..<2.0.0.
'calder-swiftui' >= 2.0.0 practically depends on 'swift-snapshot-testing' 3.1.0..<5.0.0 because no versions of 'calder-swiftui' match the requirement 2.0.1..<3.0.0 and 'calder-swiftui' 2.0.0 depends on 'swift-snapshot-testing' 3.1.0..<5.0.0.
```

## Why it happens

Calder depends on forks of the two packages, `modern-swift-dev/swift-snapshot-testing` and `modern-swift-dev/swift-markdown-ui`. Swift Package Manager identifies a package by the last part of its URL, so a fork and its original are the same package to it. Their version ranges don't overlap, so no version fits both.

## Use the forks instead

Their modules are still called `SnapshotTesting` and `MarkdownUI`, so your imports stay the same:

```swift title="Package.swift"
.package(url: "https://github.com/modern-swift-dev/swift-snapshot-testing", from: "4.0.0"),
.package(url: "https://github.com/modern-swift-dev/swift-markdown-ui", from: "3.7.0")
```

A package that you depend on can cause the same conflict, if it depends on one of the originals. There is no workaround in that case.
