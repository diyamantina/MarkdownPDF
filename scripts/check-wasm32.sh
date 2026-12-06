#!/usr/bin/env bash
# The WebAssembly (wasm32) gate of the engine. On wasm32 `Int` is 32 bits, so an integer literal above 2147483647 that is stored
# in an `Int` does not compile, and a conversion of a large Double to `Int` traps. The core target must build there (the
# pdf.aleahim.com playground is the engine compiled for wasm32-unknown-wasip1).
#
# Usage:
#   bash scripts/check-wasm32.sh              the literal scan (no toolchain, about a second; the pre-push hook runs it)
#   bash scripts/check-wasm32.sh --self-test  proves the scan is red on a planted literal and green on typed and floating ones
#   bash scripts/check-wasm32.sh --build      the real build for wasm32 with the Swift wasm SDK (a full build; the heavy run names it)
#
# The scan finds a decimal literal of 2147483648 or more in Sources/MarkdownPDF that is not typed on its line (`Int64`, `UInt64`,
# `Double`, `Float`, `CGFloat`) and carries no `wasm32-ok:` comment saying why it is safe. It does not read hexadecimal literals
# (there is none that large today; the build finds one) and it cannot see an overflow that happens while the program runs: the
# build proves that every literal compiles, nothing proves that no large Double is converted to `Int`. The Double to `Int`
# conversions are reviewed by hand, and the one chart number conversion that could trap is bounded by `Int.max`.
#
# --build needs the toolchain and the SDK of the same version: set SWIFT to that toolchain's swift (the one on the path of a
# machine with Xcode cannot import the wasm SDK), WASM_SDK to the SDK's name (`swift sdk list`), and SCRATCH to a folder on the
# external disk for the build products and caches.

set -euo pipefail

ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
cd "$ROOT"

readonly LIMIT=2147483647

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
    while IFS= read -r f; do files+=("$f"); done < <(find Sources/MarkdownPDF -name '*.swift' | sort)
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
    printf '// swift-tools-version: 6.1\nimport PackageDescription\n\nlet package = Package(\n    name: "wasm32-probe",\n    dependencies: [.package(path: "%s")],\n    targets: [.target(name: "Probe", dependencies: [.product(name: "MarkdownPDF", package: "%s")])],\n)\n' \
        "$ROOT" "$(basename "$ROOT")" > "$consumer/Package.swift"
    printf 'import MarkdownPDF\n' > "$consumer/Sources/Probe/Probe.swift"
    (cd "$consumer" && "$SWIFT" build --swift-sdk "$WASM_SDK" -c release \
        --scratch-path "$SCRATCH/build" --cache-path "$SCRATCH/cache" --security-path "$SCRATCH/security")
}

case "${1:-}" in
    --self-test) self_test ;;
    --build) scan_sources; build ;;
    "") scan_sources && echo "check-wasm32: no literal above 2147483647 in Sources/MarkdownPDF without a type or a reason" ;;
    *) echo "usage: scripts/check-wasm32.sh [--self-test|--build]" >&2; exit 2 ;;
esac
