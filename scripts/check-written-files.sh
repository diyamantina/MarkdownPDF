#!/usr/bin/env bash
# Checks every PDF the tests render, not only the corpus documents (issue 69).
#
# The tests are built once with KEEP_WRITTEN_FILES, so that each rendered file is also written to a temporary
# directory, and then the walk of PDFKeptFileTests runs over that directory. Uses its own scratch directory, so the
# ordinary build is not disturbed. SWIFT_TEST_ARGS adds arguments to `swift test` (for example cache paths).
set -euo pipefail
cd "$(dirname "$0")/.."

work="$(mktemp -d "${TMPDIR:-/tmp}/written-files.XXXXXX")"
trap 'rm -rf "$work"' EXIT
mkdir "$work/files"

read -r -a extra <<< "${SWIFT_TEST_ARGS:-}"
build=(--scratch-path .build/written-files -Xswiftc -DKEEP_WRITTEN_FILES)

MARKDOWNPDF_WRITTEN_FILES="$work/files" swift test "${build[@]}" ${extra[@]+"${extra[@]}"} > "$work/render.log" 2>&1 \
    || { tail -40 "$work/render.log" >&2; exit 1; }
MARKDOWNPDF_CHECK_WRITTEN="$work/files" swift test "${build[@]}" ${extra[@]+"${extra[@]}"} --filter PDFKeptFileTests \
    > "$work/check.log" 2>&1 || { tail -60 "$work/check.log" >&2; exit 1; }
grep -E 'checked [0-9]+ distinct files' "$work/check.log"
