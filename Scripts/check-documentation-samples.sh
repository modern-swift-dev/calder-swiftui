#!/usr/bin/env bash
# Compiles the Swift samples of the README, the guides, and the DocC catalogs, so they can't drift from the API.
#
# The samples of a page form one program in Swift 6 mode, as if a reader pasted them into one file in order.
# A sample can therefore use what the page showed before it. Two comments change that:
#
#   <!-- separate example -->        The next sample starts a new program.
#   <!-- not compiled: <reason> -->  The next sample is skipped.
#
# Samples titled Package.swift are parts of a manifest and are skipped too.
#
# The programs are compiled for iOS, which has every component. This needs no simulator.
set -euo pipefail

cd "$(dirname "$0")/.."
programs="$(mktemp -d)"
trap 'rm -rf "$programs"' EXIT

sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
target=arm64-apple-ios18.0
scratch_path="${SCRATCH_PATH:-.build/documentation-samples}"
build=(swift build --triple "$target" --sdk "$sdk" --scratch-path "$scratch_path")
if ! "${build[@]}" >"$programs/build.log" 2>&1; then
    cat "$programs/build.log" >&2
    exit 1
fi
products="$("${build[@]}" --show-bin-path)"
# CalderTheme uses MarkdownUI, which uses the C modules of swift-cmark.
cmark="$scratch_path/checkouts/swift-cmark"

while IFS= read -r page; do
    awk -v page="$page" -v prefix="$programs/$(tr '/ ' '--' <<< "${page%.md}")" '
        function start() { program = sprintf("%s-%d.swift", prefix, ++count) }
        BEGIN { start() }
        # A sample that the rules below would miss must not pass unnoticed.
        function fail(message) { printf "%s:%d: error: %s\n", page, NR, message > "/dev/stderr"; exit 1 }
        function is_fence() { return $0 ~ /^```swift( title="[^"]+")?$/ }
        !inside && tolower($0) ~ /^[ \t>]*```+[ \t]*swift/ && !is_fence() { fail("write this fence as ```swift, without indentation") }
        !inside && skip && NF && !is_fence() { fail("expected the sample that is not compiled") }
        /^<!-- separate example -->$/ { start(); next }
        /^<!-- not compiled: .* -->$/ { skip = 1; next }
        !inside && is_fence() {
            inside = 1
            if ($0 ~ / title="Package\.swift"$/) skip = 1
            if (!skip) printf "#sourceLocation(file: \"%s\", line: %d)\n", page, NR + 1 > program
            next
        }
        /^```$/ && inside { inside = 0; skip = 0; next }
        inside && !skip { print > program }
    ' "$page"
done < <(printf '%s\n' README.md; find Documentation/Site Sources -name '*.md' | sort)

compile() {
    options=(-swift-version 6 -sdk "$2" -target "$3" -I "$1" -module-name Example -warnings-as-errors
        -I "$4/src/include" -I "$4/extensions/include")
    # A page that shows a whole app has an @main type instead of top-level code.
    if grep -q '^@main' "$5"; then
        options+=(-parse-as-library)
    fi
    # Emitting SIL, unlike type checking, also diagnoses data races.
    xcrun swiftc "${options[@]}" -emit-sil -o /dev/null "$5"
}
export -f compile

find "$programs" -name '*.swift' -print0 | xargs -0 -n 1 -P 4 bash -c 'compile "$@"' _ "$products" "$sdk" "$target" "$cmark"
echo "Compiled the samples of $(find "$programs" -name '*.swift' | wc -l | tr -d ' ') programs."
