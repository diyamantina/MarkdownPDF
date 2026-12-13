#!/bin/sh
# check-package-namespace.sh: every public type of this package is written MarkdownPDF.<Area>.<Name>.
#
# It refuses a public type declared at file scope under any name except the root, `MarkdownPDF`. A type under the root is declared
# in an `extension MarkdownPDF.<Area>` block, so it never starts at the first column with `public`.
set -u

usage="usage: sh scripts/check-package-namespace.sh [--self-test | --help]"

help() {
    cat <<'HELP'
NAME
  check-package-namespace.sh: checks that no public type of this package has a flat name

WHEN TO USE IT
  Before you commit Swift code, and in the gate of the repository. A public type of this package is written
  MarkdownPDF.<Area>.<Name>, each area a caseless enum, one file for each type named after it. It refuses a public type
  declared at file scope under any name except the root, MarkdownPDF. It checks nothing else.

USAGE
  sh scripts/check-package-namespace.sh
  sh scripts/check-package-namespace.sh --self-test
  sh scripts/check-package-namespace.sh --help

EXAMPLES
  sh scripts/check-package-namespace.sh
    package-namespace: clean (no flat public type)
  a file that declares `public struct PDFThing {}`
    package-namespace: Sources/.../File.swift:1: ... a public type at file scope

OUTPUT AND EXIT CODES
  Prints one line when clean, or one line for each file and line that breaks the rule. Exit 0 clean; 1 a flat public
  type, or a failed self-test; 2 a wrong use.

FILES AND ENVIRONMENT
  Reads the Swift files under Sources/. With --self-test it makes a small folder under TMPDIR and removes it.

SAFETY
  It changes nothing in the repository.

SEE ALSO
  Docs/api-names-1-0.tsv, the list of public names.

VERSION
  check-package-namespace.sh 2026-12-13
HELP
}

check() {
    found=$(grep -rnE --include='*.swift' \
        '^(@[A-Za-z_]+(\([^)]*\))? )*(public|open) (final |indirect )?(struct|enum|class|protocol|actor|typealias) ' "$1/Sources" |
        grep -vE 'public enum MarkdownPDF( |:|\{|$)')
    if [ -n "$found" ]; then
        echo "$found" | while IFS= read -r line; do
            echo "package-namespace: ${line#"$1"/}: a public type at file scope; declare it in an extension of MarkdownPDF.<Area>"
        done
        return 1
    fi
}

case "${1:-}" in
    "") ;;
    --self-test)
        work=$(mktemp -d "${TMPDIR:?}/pkgns.XXXXXX") || exit 2
        mkdir -p "$work/Sources/Planted"
        printf 'public enum MarkdownPDF {}\npublic struct PlantedFlatName {}\n' > "$work/Sources/Planted/Planted.swift"
        out=$(check "$work")
        rm -rf "$work"
        case "$out" in
            *Planted.swift:2:*) ;;
            *) echo "package-namespace: self-test FAILED (the planted flat name was not found)" >&2; exit 1 ;;
        esac
        ;;
    --help | -h | help) help; exit 0 ;;
    *) echo "package-namespace: unknown argument $1" >&2; echo "$usage" >&2; exit 2 ;;
esac

cd "$(dirname "$0")/.." || exit 2
if check "$PWD"; then
    echo "package-namespace: clean (no flat public type)"
    exit 0
fi
exit 1
