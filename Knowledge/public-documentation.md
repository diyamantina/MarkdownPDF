# Keeping every public symbol documented, and what DocC builds

The gate is `scripts/check-documented.sh`; the pre-push hook runs its self-test and then the check.

- MEASURED (`bash scripts/check-documented.sh`, then the same with an undocumented property planted): the clean tree gives
  exit 0, the planted tree exit 1 with the file and line. The clean run took 13 seconds after a build.
- MEASURED: the compiler's symbol list also holds an `extension` block of another module's type (kind `swift.extension`)
  as a symbol of its own, without a comment. The checker skips that kind; the type is counted where it is declared.
- MEASURED (`mktemp -u -d` with `TMPDIR` set elsewhere, which only prints the name): on a Mac, with no template the
  name is under `/var/folders`, not under `TMPDIR`. With a template that starts with `$TMPDIR` it is under `TMPDIR`,
  which is why the script gives one.
- MEASURED: the `swiftc` inside the Xcode toolchain, run by its own path, ends with "unable to load standard library"
  for lack of an SDK path; `xcrun swiftc` compiles.
- MEASURED (`swift package generate-documentation --target NAME` for each of the five targets): a double-backtick link to
  a symbol of another target does not resolve and is a warning (38 in `LongDocuments.md` of the catalogue target, 5 in
  `MarkdownPDF` to `ExtendedMarkdown`, 1 in the Linux renderer). Such a name is written as code, in single backticks,
  with dots. After that all five build with no warning.
- UNVERIFIED: whether a combined documentation build of several targets would resolve those links. The catalogue's
  pages are not in the archive of `MarkdownPDF`, which holds its doc comments only.
