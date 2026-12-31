# Contributing

## Set up the repository

Install the tools listed in `Mintfile` and enable the pre-commit hooks. The `Mintfile` pins the SwiftFormat, SwiftLint, and xcbeautify versions, so a new release of a tool can't break `make lint` or reformat unrelated files. To update a tool, change its version there and run `mint bootstrap` again:

```sh
make setup
```

## Validate a change

Format and lint Swift files before running tests. `make lint` also fails when SwiftFormat would change a file:

```sh
make format
make lint
make test
```

The package declares macOS, iOS, tvOS, watchOS, and visionOS support. Run the matching platform target when a change touches platform-specific code:

```sh
make test-ios
make test-tvos
make test-watchos
make test-visionos
```

`make test` runs the macOS tests followed by every platform target above.

### Simulator runtimes and snapshot baselines

Use Xcode 27.3. `make test-ios` runs on the iPhone 17 Pro simulator with iOS 27.3, the runtime the snapshot baselines were recorded on; the tvOS, watchOS, and visionOS targets use their 27.3 runtimes. Install runtimes with `xcodebuild -downloadPlatform <platform>`. The `make test-*` targets create their simulator with `Scripts/ensure-simulator.sh` when it doesn't exist; set `IOS_RUNTIME` or `OTHER_RUNTIME`, or pass a `*_DESTINATION` such as `IOS_DESTINATION='id=<udid>'`, to use another runtime or device.

Record and verify iOS snapshots using Xcode 27.3 and the iPhone 17 Pro simulator running iOS 27.3. Newer iOS runtimes can render differently even with the same Xcode and SDK. When intentionally changing a runtime, update `IOS_RUNTIME` in the `Makefile`, and re-record the affected snapshots.

## Documentation

The guides are Markdown files in [Documentation/Site](Documentation/Site), and the DocC catalogs are beside the sources of each module. The [central documentation repository](https://github.com/modern-swift-dev/docs) builds them into the website. Its [README](https://github.com/modern-swift-dev/docs/blob/main/README.md) explains how guides are organized and how to preview them. A change appears on the website after the next release of this package. Do not commit generated HTML to this repository.

The README of this repository only introduces the package. Put everything else in a guide or a DocC article.

Run `make check-documentation-samples` after changing a page or a public API. It compiles every Swift sample of the README, the guides, and the DocC catalogs for iOS, and needs no simulator. The samples of a page form one program, so a sample can use what the page showed before it. Put `<!-- separate example -->` above a sample that starts over, and `<!-- not compiled: reason -->` above one that is not code to run. Samples with the title `Package.swift` are skipped.

The pictures of the guides are crops of the snapshot images in `Tests/CalderThemeTests/__Snapshots__/PreviewSnapshotTests`, with light mode on the left and dark mode on the right. When a snapshot changes, make its picture again.

## Build the release documentation archive

```sh
make documentation
```

The command builds the four DocC archives, one per library product, and writes `.build/documentation/Calder-Documentation.zip`. This archive is separate from the Pages site.

Each archive documents the macOS and the iOS API together, so the script needs the iOS platform as well (`xcodebuild -downloadPlatform iOS`). It builds both, merges their symbol graphs with `jq`, and fails if a symbol that only one of them declares is missing. A catalog link to a type that AppKit declares on macOS and UIKit on iOS, such as `NSLayoutConstraint`, goes through `UIKit`.

## Publish a release

CI doesn't run the tests of Calder, so run `make lint`, `make test`, and `make check-documentation-samples` with Xcode 27.3 first. Then push a `MAJOR.MINOR.PATCH` tag without a `v` prefix, such as `1.0.0`, to run the release workflow in `.github/workflows/release.yml`. It compiles the documentation samples, runs `make documentation`, and attaches `Calder-Documentation.zip` to the GitHub release for that tag. If the release does not exist yet, the workflow creates it with generated release notes.
