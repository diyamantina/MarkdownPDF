#!/usr/bin/env bash
# The WebAssembly (wasm32) gate of the engine. On wasm32 `Int` is 32 bits, so an integer literal above 2147483647 that is stored
# in an `Int` does not compile, and a conversion of a large Double to `Int` traps. The core target must build there (the
# pdf.aleahim.com playground is the engine compiled for wasm32-unknown-wasip1).
#
# Usage:
#   bash scripts/check-wasm32.sh              the literal scan (no toolchain, about a second; the pre-push hook runs it)
#   bash scripts/check-wasm32.sh --self-test  proves the scan is red on a planted literal and green on typed and floating ones
#   bash scripts/check-wasm32.sh --build      the real build for wasm32 with the Swift wasm SDK (a full build; the heavy run names it)
#   bash scripts/check-wasm32.sh --run        runs the built module under wasmkit (set WASMKIT) on nested lists and quotes, a plain page and a
#                                             chart above 2^31; each must exit 0 and write a PDF. STACK_BYTES=65536 (set for --build too)
#                                             is the negative control: the nested inputs must then fail.
#
# The scan finds a decimal literal of 2147483648 or more in Sources/MarkdownPDF or Sources/MarkdownPDFCode that is not typed on its line (`Int64`, `UInt64`,
# `Double`, `Float`, `CGFloat`) and carries no `wasm32-ok:` comment saying why it is safe. It does not read hexadecimal literals
# (there is none that large today; the build finds one) and it cannot see an overflow that happens while the program runs: the
# build proves that every literal compiles, nothing proves that no large Double is converted to `Int`. The Double to `Int`
# conversions are reviewed by hand, and the chart number conversion that trapped is now an `Int64` one (--run renders a chart above 2^31).
#
# --build needs the toolchain and the SDK of the same version: set SWIFT to that toolchain's swift (the one on the path of a
# machine with Xcode cannot import the wasm SDK), WASM_SDK to the SDK's name (`swift sdk list`), and SCRATCH to a folder on the
# external disk for the build products and caches.

set -euo pipefail

ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
cd "$ROOT"

readonly LIMIT=2147483647
# The stack the wasm module is linked with. The linker default is 64 KiB (MEASURED: it fails seven of the eight --run inputs). With 256 KiB
# the nesting 16 deep inputs still fail, with 1 MiB all eight pass, so 4 MiB is four times the smallest size measured to pass
# (the sizes between 256 KiB and 1 MiB were not tried).
readonly STACK_BYTES=${STACK_BYTES:-4194304}

# Prints "file:line: text" for each literal that does not fit a 32-bit Int and is not typed or excused. Reads the files named.
scan() {
    local found=0 file line number digits text trimmed tokens token
    for file in "$@"; do
        while IFS= read -r line; do
            number=${line%%:*}
            text=${line#*:}
            # A comment line holds no code.
            case "$text" in *[![:space:]]*) ;; *) continue ;; esac
            trimmed=${text#"${text%%[![:space:]]*}"}
            case "$trimmed" in //*) continue ;; esac
            case "$text" in *"wasm32-ok:"*) continue ;; esac
            case "$text" in *Int64*|*UInt64*|*Double*|*Float*|*CGFloat*) continue ;; esac
            # Each run of digits and underscores that starts a token: not after a letter, digit, underscore or point, not before a point or exponent.
            # (A command substitution, not a nested process substitution: bash 3.2 of macOS crashes on the nesting.)
            tokens=$(printf '%s\n' "${text%%//*}" | grep -oE '(^|[^0-9A-Za-z_.])[0-9][0-9_]{9,}([^0-9A-Za-z_.]|$)' | grep -oE '[0-9][0-9_]+' || true)
            for token in $tokens; do
                digits=${token//_/}
                if [ "${#digits}" -gt 10 ] || { [ "${#digits}" -eq 10 ] && [ "$digits" -gt "$LIMIT" ]; }; then
                    printf '%s:%s: the literal %s does not fit a 32-bit Int (wasm32): type it Int64 or UInt64, or say why with a "wasm32-ok:" comment\n' "$file" "$number" "$token"
                    found=1
                fi
            done
        done < <(grep -n '' "$file")
    done
    return "$found"
}

scan_sources() {
    local files=()
    while IFS= read -r f; do files+=("$f"); done < <(find Sources/MarkdownPDF Sources/MarkdownPDFCode -name '*.swift' | sort)
    scan "${files[@]}"
}

self_test() {
    local dir
    dir=$(mktemp -d "${TMPDIR:?set TMPDIR to a folder on the external disk}/check-wasm32.XXXXXX")
    trap 'rm -rf "$dir"' RETURN
    printf 'static let largestMax = 1_000_000_000_000\n' > "$dir/red.swift"
    printf 'let big = 2147483648\n' > "$dir/red2.swift"
    printf 'static let largestMax: Int64 = 1_000_000_000_000\nlet a = 2147483647\nlet k = 0.5522847498307936 * r\nlet b = 1.0e10 // 12345678901\nlet c = 9_999_999_999_999 // wasm32-ok: a Double in the next line\n' > "$dir/green.swift"
    scan "$dir/red.swift" > /dev/null && { echo "self-test: the scan did not flag a 1_000_000_000_000 stored in an Int" >&2; return 1; }
    scan "$dir/red2.swift" > /dev/null && { echo "self-test: the scan did not flag 2147483648" >&2; return 1; }
    scan "$dir/green.swift" > /dev/null || { echo "self-test: the scan flagged a typed, a small, a floating or an excused literal" >&2; return 1; }
    echo "check-wasm32 self-test: ok (red on 1_000_000_000_000 and 2147483648, green on typed, small, floating and excused)"
}

build() {
    : "${SWIFT:?set SWIFT to the toolchain swift that matches the wasm SDK}"
    : "${WASM_SDK:?set WASM_SDK to the wasm SDK name (swift sdk list)}"
    : "${SCRATCH:?set SCRATCH to a folder on the external disk}"
    # The engine is built as a dependency of a one-target consumer package, as the playground builds it, and not as the root: as the root,
    # SwiftPM also evaluates the manifest of its documentation plugin (swift-docc-plugin and swift-docc-symbolkit), and the 6.3.3 compiler
    # crashes on that host-side manifest on a Mac with the macOS 27.2 SDK (issue 2026-12-06-the-wasm32-build-crashes-the-compiler-on-a-dependency-manifest).
    # A dependency's own plugin dependencies are not resolved, and what is built for wasm32 is the same engine source.
    local consumer="$SCRATCH/consumer"
    rm -rf "$consumer"
    mkdir -p "$consumer/Sources/Probe"
    printf '// swift-tools-version: 6.1\nimport PackageDescription\n\nlet package = Package(\n    name: "wasm32-probe",\n    dependencies: [.package(path: "%s")],\n    targets: [.executableTarget(name: "Probe", dependencies: [.product(name: "MarkdownPDF", package: "%s")])],\n)\n' \
        "$ROOT" "$(basename "$ROOT")" > "$consumer/Package.swift"
    printf 'import Foundation\nimport MarkdownPDF\n\n// Markdown on standard input, a PDF on standard output, default options; with the argument --tagged, a tagged PDF.\nlet tagged = CommandLine.arguments.dropFirst().contains("--tagged")\nlet markdown = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)\ndo {\n    FileHandle.standardOutput.write(try MarkdownPDFRenderer(options: PDFOptions(title: "wasm32 probe", taggedPDF: tagged ? .enabled : .disabled)).render(markdown: markdown))\n} catch {\n    FileHandle.standardError.write(Data("render error: \\(error)\\n".utf8))\n    exit(1)\n}\n' > "$consumer/Sources/Probe/main.swift"
    # The wasm stack is 64 KiB unless it is linked larger, and a nested container (a list in a list, a quote in a list, a quote in a quote) overflows
    # it: it traps or hangs (Knowledge/wasm32-build.md). A package cannot set a linker flag for its consumers, so every program built on the engine for
    # wasm32 passes this one itself, as the playground does.
    (cd "$consumer" && "$SWIFT" build --swift-sdk "$WASM_SDK" -c release --product Probe \
        --scratch-path "$SCRATCH/build" --cache-path "$SCRATCH/cache" --security-path "$SCRATCH/security" \
        -Xlinker -z -Xlinker "stack-size=$STACK_BYTES")
}

# Runs the built module under wasmkit on nested containers, the plain page and a chart above 2^31. Each must exit 0 inside the time limit
# and write a PDF (starts with %PDF-, ends with %%EOF). STACK_BYTES=65536 must make most of them fail: that is the negative control.
run() {
    : "${WASMKIT:?set WASMKIT to the full path of wasmkit (its --dir must name an ancestor of the folder of the module, Bundle.main traps otherwise)}"
    local wasm="$SCRATCH/build/wasm32-unknown-wasip1/release/Probe.wasm" inputs="$SCRATCH/inputs" name pad pre i j failures=0 pid
    [ -f "$wasm" ] || { echo "check-wasm32 --run: no module at $wasm (run --build first)" >&2; return 1; }
    rm -rf "$inputs"
    mkdir -p "$inputs"
    printf -- '- one\n  - two\n' > "$inputs/list-in-list.md"
    printf -- '- one\n  > two\n' > "$inputs/quote-in-list.md"
    printf -- '> - one\n' > "$inputs/list-in-quote.md"
    printf '> one\n>\n> > two\n' > "$inputs/quote-in-quote.md"
    printf '# A plain page\n\nSome **bold**, *italic*, `code`, [a link](https://example.com).\n\n- one\n- two\n  - nested\n\n1. first\n2. second\n\n| Name | Count |\n|------|------:|\n| a | 1 |\n\n```swift\nlet answer = 42\n```\n\n> A quotation.\n\nInline math: $x^2 + y^2 = z^2$.\n' > "$inputs/plain-page.md"
    printf '```chart\ntype: line\nx: 1, 2, 3\nseries: Count = 3000000000, 4000000000, 5000000000\n```\n' > "$inputs/chart-above-2-pow-31.md"
    for name in list quote; do
        : > "$inputs/$name-16-deep.md"
        pad=""
        pre=""
        for ((i = 0; i < 16; i++)); do
            if [ "$name" = list ]; then
                printf -- '%s- level %d\n' "$pad" "$i" >> "$inputs/$name-16-deep.md"
                pad="$pad  "
            else
                pre="$pre> "
                printf '%slevel %d\n%s\n' "$pre" "$i" "${pre// /}" >> "$inputs/$name-16-deep.md"
            fi
        done
    done
    # A tagged document with links: an inline link, a link that wraps over lines, a link at the end of a line, and a list item with a link, so
    # that the tagged writer, the Link element and the reader-side object references run on this stack. Its output is also checked below for
    # a Link structure element and an object reference (a program that skipped the tagged path would still write a PDF).
    # What the negative control shows (MEASURED 2026-12-07): at STACK_BYTES=65536 this input traps (out of bounds memory access), like
    # plain-page.md and most others, so it needs the large stack. It does NOT show that the Link code or the reader-side recursion is what
    # needs it: do not read the control as proof of the new recursion (a tagged input without links against one with links, at a stack
    # between the two, would be the sharper proof and was not run).
    printf '# Tagged links\n\nAn inline [link](https://example.com/a) in a paragraph, then a [link that wraps over more than one line because it holds many many many many many many many words](https://example.com/b) and a last one at the end of a line [end](https://example.com/c)\nnext line.\n\n- an item with [a link](https://example.com/d)\n' > "$inputs/tagged-links.md"
    for name in "$inputs"/*.md; do
        local args=()
        case "$(basename "$name")" in tagged-*) args=(--tagged) ;; esac
        "$WASMKIT" run --dir "$SCRATCH" "$wasm" ${args[@]+"${args[@]}"} < "$name" > "$name.pdf" 2> "$name.err" &
        pid=$!
        ( sleep 60; kill "$pid" 2>/dev/null ) &
        if wait "$pid" && [ "$(head -c 5 "$name.pdf")" = "%PDF-" ] && tail -c 8 "$name.pdf" | grep -q '%%EOF' \
            && { [ ${#args[@]} -eq 0 ] || { grep -aq '/S /Link' "$name.pdf" && grep -aq '/Type /OBJR' "$name.pdf"; }; }; then
            echo "ok    $(basename "$name") ($(wc -c < "$name.pdf" | tr -d ' ') bytes)"
        else
            echo "FAIL  $(basename "$name"): $(head -c 60 "$name.err" | head -1)"
            failures=$((failures + 1))
        fi
    done
    # The browser condition: a page gives the module three file descriptors and NO preopened directory. Foundation's Bundle.main traps there
    # (the engine does not touch it on WASI since 2026-12-07), so the plain page and a glyph line must render with no --dir at all.
    printf '# Glyphs\n\nCyrillic: Привет мир. Hebrew: שלום. Emoji: 😀 ✓ →\n' > "$inputs/glyphs.md"
    for name in "$inputs/plain-page.md" "$inputs/glyphs.md"; do
        "$WASMKIT" run "$wasm" < "$name" > "$name.nopreopen.pdf" 2> "$name.nopreopen.err" &
        pid=$!
        ( sleep 60; kill "$pid" 2>/dev/null ) &
        if wait "$pid" && [ "$(head -c 5 "$name.nopreopen.pdf")" = "%PDF-" ]; then
            echo "ok    $(basename "$name") with no preopened directory"
        else
            echo "FAIL  $(basename "$name") with no preopened directory: $(head -c 60 "$name.nopreopen.err" | head -1)"
            failures=$((failures + 1))
        fi
    done
    # The bundled fonts, found through a real preopened folder. On WASI Bundle(url:) is nil even for a readable resource folder (MEASURED,
    # Knowledge/wasm32-build.md), so the engine reads MarkdownPDF_MarkdownPDF.resources/Fonts beside the module by URL. The glyph line must come
    # out with the Twemoji face in it (its name is in the PDF). Control: the same module with the one file Twemoji.ttf removed from its folder
    # must come out WITHOUT it (the visible fallback is the engine's base path: the colour face is absent from the PDF), so a check that cannot
    # fail cannot pass here.
    local release plant="$SCRATCH/font-plant"
    release=$(dirname "$wasm")
    if [ -d "$release/MarkdownPDF_MarkdownPDF.resources/Fonts" ]; then
        "$WASMKIT" run --dir "$SCRATCH" "$wasm" < "$inputs/glyphs.md" > "$inputs/glyphs.fonts.pdf" 2> "$inputs/glyphs.fonts.err" || true
        if grep -aq 'BaseFont /[A-Z]*+Twemoji' "$inputs/glyphs.fonts.pdf"; then
            echo "ok    glyphs with the font folder preopened: the Twemoji face is in the PDF"
        else
            echo "FAIL  glyphs with the font folder preopened: no Twemoji face in the PDF ($(head -c 60 "$inputs/glyphs.fonts.err" | head -1))"
            failures=$((failures + 1))
        fi
        rm -rf "$plant"
        mkdir -p "$plant"
        cp "$wasm" "$plant/Probe.wasm"
        cp -R "$release/MarkdownPDF_MarkdownPDF.resources" "$plant/MarkdownPDF_MarkdownPDF.resources"
        rm "$plant/MarkdownPDF_MarkdownPDF.resources/Fonts/Twemoji.ttf"
        "$WASMKIT" run --dir "$plant" "$plant/Probe.wasm" < "$inputs/glyphs.md" > "$inputs/glyphs.plant.pdf" 2> "$inputs/glyphs.plant.err" || true
        if [ "$(head -c 5 "$inputs/glyphs.plant.pdf")" = "%PDF-" ] && ! grep -aq 'BaseFont /[A-Z]*+Twemoji' "$inputs/glyphs.plant.pdf"; then
            echo "ok    glyphs with Twemoji.ttf removed from the folder: a PDF without the Twemoji face (the planted fault is seen)"
        else
            echo "FAIL  glyphs with Twemoji.ttf removed from the folder still has the face, or no PDF"
            failures=$((failures + 1))
        fi
    else
        echo "FAIL  no MarkdownPDF_MarkdownPDF.resources/Fonts beside $wasm: the font check cannot run"
        failures=$((failures + 1))
    fi
    [ "$failures" -eq 0 ] || { echo "check-wasm32 --run: $failures input(s) failed with a stack of $STACK_BYTES bytes" >&2; return 1; }
    echo "check-wasm32 --run: all inputs rendered with a stack of $STACK_BYTES bytes"
}

case "${1:-}" in
    --self-test) self_test ;;
    --build) scan_sources; build ;;
    --run) run ;;
    "") scan_sources && echo "check-wasm32: no literal above 2147483647 in Sources/MarkdownPDF and Sources/MarkdownPDFCode without a type or a reason" ;;
    *) echo "usage: scripts/check-wasm32.sh [--self-test|--build|--run]" >&2; exit 2 ;;
esac
