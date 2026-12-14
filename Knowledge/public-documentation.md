# Keeping every public symbol documented, and what DocC builds

The gate is `scripts/check-documented.sh`; the pre-push hook runs its self-test and then the check.

- MEASURED (`bash scripts/check-documented.sh`, then the same with an undocumented property planted): the clean tree gives
  exit 0, the planted tree exit 1 with the file and line. The clean run took 13 seconds after a build.
- MEASURED: the compiler's symbol list also holds an `extension` block of another module's type (kind `swift.extension`)
  as a symbol of its own, without a comment. The checker skips that kind; the type is counted where it is declared.
- MEASURED: on a Mac, `mktemp -d` with no template does not put the folder under `TMPDIR`. With a template that starts
  with `$TMPDIR` it does. (Read in the manual page as the reason; the script uses the template.)
- MEASURED: the `swiftc` inside the Xcode toolchain, run by its own path, ends with "unable to load standard library"
  for lack of an SDK path; `xcrun swiftc` compiles.
- MEASURED (`swift package generate-documentation --target MarkdownPDFDocumentation`): the build succeeds with 38
  warnings, links from `LongDocuments.md` to symbols of `MarkdownPDF`. The target depends on nothing, so its catalogue
  cannot see the library.
- MEASURED (the same for `--target MarkdownPDF`): the build succeeds with 5 warnings, links in doc comments to
  `ExtendedMarkdown` symbols under `MarkdownPDF.Input`. That archive holds the doc comments; the catalogue's pages are
  not in it.
