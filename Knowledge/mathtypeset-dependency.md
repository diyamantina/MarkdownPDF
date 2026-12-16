# What a change of MathTypeset does to our PDFs

## A fresh clone takes the newest MathTypeset

Until 2026-12-16; since then `Package.resolved` is tracked, and a fresh clone builds the commits named there. To take a newer MathTypeset, run `swift package update MathTypeset`, run the tests and commit the file.

MEASURED on 2026-12-13 (`git check-ignore -v Package.resolved`, and `Package.swift`): the dependency is declared by
branch `main` and `Package.resolved` is ignored. A fresh clone or a clean build resolves the newest commit of that
branch, while an older local clone keeps the commit it resolved first. TileDown tracks its resolved file, so it stays on
the commit named there.

## MathTypeset names its types by area (2026-12-15)

MEASURED (the build and the full suite on branch `follow-mathtypeset-nesting` against MathTypeset's branch `nest-public-api-issue-3`, 1169 tests in 158 suites and 10 in 1, all passed): MathTypeset's types are `MathTypeset.<Area>.<Name>` and this package follows them in 7 source files and 6 test files. No public symbol of this package names a MathTypeset type (a search of the public declarations), so no consumer of MarkdownPDF is source-broken by it. MEASURED: 10 of 10 PDFs of a corpus of ten documents (plain, math off, inline, display, matrices, accents, boxed and colour, text and delimiters, scripts and limits, a mixed page) are byte-identical by `cmp` between MarkdownPDF `891d906` with MathTypeset `a243288` and MarkdownPDF `47158a9` with MathTypeset `cb7b815`; each document rendered twice in one process gives equal bytes. The same suite then passed on `9be9136` against MathTypeset's main (`cb7b815`). UNVERIFIED: Linux and wasm renders, and the host CI.

## Compare the renders before adopting

MEASURED on 2026-12-13: MathTypeset `f0157bc` against `c983f601`, 1975 Markdown files rendered with formula typesetting
on, one SHA-256 for each PDF. 6 differed. The method:

1. Export the engine at one commit with `git archive` into a scratch folder.
2. In the copy, declare MathTypeset by `revision:` in place of `branch:`, and add a test that renders a list of files and
   writes one hash line for each.
3. Run it at the old revision, then at the new one, and compare the two lists.
4. For the files that differ, run at the commits in between to name the cause. After each run read the revision in
   `Package.resolved`: a substitution that fails leaves the old manifest in place, and the run then proves nothing.
   This happened once here.
5. Read both PDFs of a differing file with `MarkdownPDF.Inspect.Reader` and compare the text.

The causes found: `1e44d96` (an integral keeps its scripts beside it in display style; all 6 files) and `8227291` (the
linearizer brackets a script base of several atoms; the text of 3 files).

The look of these pages was judged by the owner on 2026-12-16: the limits of an integral belong above and below the sign in display style, so
MathTypeset went back to that. Its `Knowledge/approved-looks.md` holds what was approved.

## The sizes of fractions, roots and scripts (2026-12-16)

The parts of a displayed fraction and the content of a root are now as large as the text; those of a fraction in a line are scripts. The owner
approved the look on a drawn sheet. MEASURED: of 1169 tests, four failed against MathTypeset `f9b8498`, all in `MarkdownMathLayoutTests`,
because they held the old sizes. Their numbers were worked out again by hand, and the suite `MathLayoutTests` passes. These tests need that
version of MathTypeset or a newer one.
