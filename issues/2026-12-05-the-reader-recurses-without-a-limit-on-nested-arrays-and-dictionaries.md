---
title: The reader recurses without a limit on nested arrays and dictionaries
state: closed
labels: [bug, before-1.0]
created: 2026-12-05
updated: 2026-12-05
---

## Fixed

The reader refuses more than 64 open arrays and dictionaries as malformed (`PDFReadScanner.maximumNestingDepth`).
Proof: `swift test --filter PDFReadNestingTests`, on a thread with a 384 KB stack. Before the fix the 65 level cases
read without an error and the 100,000 level case ended the process (signal 10). The page tree and structure tree
walks are a separate open file.

## What happens

`Sources/MarkdownPDF/PDFReadScanner.swift` reads an object by recursion: `value(allowReferences:)` calls itself
for each member of an array (line 89) and calls `dictionaryBody`, which calls `value` again (line 161). Nothing
counts the depth. A file whose object nests arrays or dictionaries deeply enough can be expected to exhaust the
stack and end the process.

## What should happen

The reader refuses the file with a typed `malformed` error at a stated nesting limit, with a test at the limit,
one above it, and a very deep case.

## How to see it

Head `1713f94`. Label: read in the source, not run. No file was built that reaches the overflow, so the depth
needed is not known.

## Severity

Medium: the reader accepts bytes it did not write, and a crash there cannot be caught by the caller.

## Related

Issue 68 asks for a corpus of hostile files and already names deep nesting. This file records the one cause
found in the code. Issue 88 was the same kind of fault in the layout, fixed with a depth limit.

## Not checked

Other recursive walks of the reader.
