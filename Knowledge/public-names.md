# Public names

DOCUMENTED (`Docs/api-public-types-1-0.txt`, `Docs/api-names-1-0.tsv`): every public type is `MarkdownPDF.<Area>.<Name>`. `scripts/check-package-namespace.sh` refuses a flat one.

- The root namespace is in a module of its own, `MarkdownPDFNamespace`, re-exported by `MarkdownPDF`. MEASURED (build of a consuming package): every target that imports it must declare it as a dependency; this package's own build does not show a missing one.
- `Markdown` cannot be an area name, since it repeats a word of the package name. The source text, parser and tree are under `Input`.
- MEASURED: `Render.Engine.swift` holds the private helper types of the layout. Only `Layout` is used from the second file (`Render.Engine+Layout.swift`), so it alone is internal; the namespacing gate allows one non-private helper in a file.

To list the public symbols again: `swift package dump-symbol-graph --minimum-access-level public`.
