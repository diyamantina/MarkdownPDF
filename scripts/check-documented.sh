#!/usr/bin/env bash
# Every public symbol of the libraries has a documentation comment.
#
#     bash scripts/check-documented.sh              makes the compiler's symbol list and checks it
#     bash scripts/check-documented.sh --self-test  runs the checker on planted lists, without building
#
# Exit 0: clean. Exit 1: symbols are listed, or a planted case was not caught. Exit 2: there is no list to read.

set -u
cd "$(dirname "$0")/.." || exit 2
ROOT=$(pwd)

# A template, because without one the Mac's mktemp ignores TMPDIR.
work=$(mktemp -d "${TMPDIR:-/tmp}/check-documented.XXXXXX") || exit 2
trap 'rm -rf "$work"' EXIT

# On a Mac the compiler needs `xcrun` to be told where its SDK is.
compiler="swiftc"
command -v xcrun > /dev/null 2>&1 && compiler="xcrun swiftc"
$compiler -module-cache-path "$work/module-cache" -o "$work/check-documented" scripts/check-documented.swift || exit 2

if [ "${1:-}" = "--self-test" ]; then
  # One symbol of each sort, as the compiler writes them: with a comment, without one, and an extension block.
  symbol() {
    printf '{"symbols":[{"kind":{"identifier":"%s"},"identifier":{"precise":"planted"},"pathComponents":["Planted"],%s"location":{"uri":"file://%s/Sources/Planted.swift","position":{"line":0}}}]}' "$1" "$2" "$ROOT"
  }
  expect() {
    mkdir -p "$work/$1"
    symbol "$2" "$3" > "$work/$1/MarkdownPDF.symbols.json"
    "$work/check-documented" "$work/$1" > /dev/null 2>&1
    got=$?
    [ "$got" -eq "$4" ] && return 0
    echo "check-documented self-test: the $1 case gave exit $got, expected $4" >&2
    exit 1
  }
  expect undocumented swift.struct "" 1
  expect documented swift.struct '"docComment":{},' 0
  expect extension swift.extension "" 0
  mkdir -p "$work/empty"
  "$work/check-documented" "$work/empty" > /dev/null 2>&1
  [ $? -eq 2 ] || { echo "check-documented self-test: an empty folder was not refused" >&2; exit 1; }
  echo "check-documented self-test: passed"
  exit 0
fi

# A list left by an earlier build would answer for symbols that are gone.
[ -d .build ] && find .build -name '*.symbols.json' -delete
swift package dump-symbol-graph --minimum-access-level public > "$work/dump.log" 2>&1 || {
  cat "$work/dump.log" >&2
  exit 2
}
"$work/check-documented" .build
