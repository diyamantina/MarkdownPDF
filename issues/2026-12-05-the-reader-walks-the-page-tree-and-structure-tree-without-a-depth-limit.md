---
title: The reader walks the page tree and the structure tree without a depth limit
state: closed
labels: [bug, before-1.0]
created: 2026-12-05
updated: 2026-12-05
---

## Fixed

The page tree, the structure tree and the outline are refused past 128 levels (`PDFReadStructure.maximumTreeDepth`).
A stream `/Length` that needs itself, found while checking the other walks, is refused too.
Proof: `swift test --filter PDFReadTreeDepthTests`, on a thread with a 384 KB stack. Before the fix the run ended the
process.

## What happens

In `Sources/MarkdownPDF/PDFReadStructure.swift`, `kids` (the structure tree) and `pageCount` (the page tree) call
themselves once for each level. Both refuse a loop. Neither limits the depth, so a file with a very long chain of
objects, each the only child of the one before, can be expected to exhaust the stack.

## What should happen

Both walks refuse the file as malformed past a stated depth, with tests at the limit, above it and far above it.
Any other walk of the same trees in `PDFDocumentReader` needs the same check.

## How to see it

Label: read in the source, not run. No such file was built.

## Related

The limit on nested arrays and dictionaries is
`2026-12-05-the-reader-recurses-without-a-limit-on-nested-arrays-and-dictionaries.md`. It does not cover these walks,
because each level here is a separate object. Issue 68 asks for a corpus of hostile files.

## Not checked

The page walk that builds the document's pages.
