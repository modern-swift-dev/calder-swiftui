#!/usr/bin/env bash

set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output_directory="$repository_root/.build/documentation"
derived_data_directory="$output_directory/DerivedData"
symbol_graph_directory="$output_directory/symbol-graphs"
archive_directory="$output_directory/archives"
archive_path="$output_directory/Calder-Documentation.zip"
modules=(CalderStdLib CalderSwiftUI CalderTheme CalderUIKit)
# A macOS build leaves out the iOS-only API, so both platforms are documented.
platforms=(macOS iOS)
configurations=(Debug Debug-iphoneos)
# Symbols that only one platform declares. A missing one means that platform was left out.
platform_symbols=(
    CalderSwiftUI:KeyboardObserver
    CalderTheme:BarcodeScanner
    CalderUIKit:UIView
    CalderUIKit:NSView
)

# The compiler names an extension after its first member, which can differ between platforms. DocC would
# then list the extended type twice, so each extension is renamed after the type it extends.
# shellcheck disable=SC2016
merge_extensions='
    ([.relationships[] | select(.kind == "extensionTo") | {key: .source, value: ("s:e:" + .target)}] | from_entries) as $names
    | def renamed: $names[.] // .;
    .symbols |= (map(select(.kind.identifier != "swift.extension"))
        + (map(select(.kind.identifier == "swift.extension") | .identifier.precise |= renamed)
            | group_by(.identifier.precise)
            | map(max_by([.docComment.lines[]?.text] | add | length))))
    | .relationships |= (map(.source |= renamed | .target |= renamed) | unique)
'

mkdir -p "$output_directory"
rm -rf "$symbol_graph_directory" "$archive_directory"
rm -f "$archive_path"
mkdir -p "$archive_directory"

for platform in "${platforms[@]}"; do
    xcodebuild docbuild \
        -scheme Calder-Package \
        -destination "generic/platform=$platform" \
        -derivedDataPath "$derived_data_directory"
done

for module in "${modules[@]}"; do
    for configuration in "${configurations[@]}"; do
        source_directory="$derived_data_directory/Build/Intermediates.noindex/Calder.build/$configuration/$module-t.build/symbol-graph"
        target_directory="$symbol_graph_directory/$module/$configuration"
        mkdir -p "$target_directory"
        cp -R "$source_directory/." "$target_directory"
        # Extensions of other modules' types are in the `Module@ExtendedModule` files.
        while IFS= read -r -d '' symbol_graph; do
            jq -c "$merge_extensions" "$symbol_graph" > "$symbol_graph.merged"
            mv "$symbol_graph.merged" "$symbol_graph"
        done < <(find "$target_directory" -name '*@*.symbols.json' -print0)
    done

    xcrun docc convert "$repository_root/Sources/$module/$module.docc" \
        --additional-symbol-graph-dir "$symbol_graph_directory/$module" \
        --fallback-display-name "$module" \
        --fallback-bundle-identifier "$module" \
        --emit-lmdb-index \
        --output-dir "$archive_directory/$module.doccarchive"
done

for platform_symbol in "${platform_symbols[@]}"; do
    module="${platform_symbol%:*}"
    symbol="${platform_symbol#*:}"
    if ! jq -e --arg symbol "$symbol" 'any(.. | objects; .title == $symbol)' \
        "$archive_directory/$module.doccarchive/index/index.json" >/dev/null; then
        echo "Expected symbol is missing from the $module documentation: $symbol" >&2
        exit 1
    fi
done

(
    cd "$archive_directory"
    zip -qry "$archive_path" "${modules[@]/%/.doccarchive}"
)

unzip -tq "$archive_path" >/dev/null
echo "Created $archive_path"
