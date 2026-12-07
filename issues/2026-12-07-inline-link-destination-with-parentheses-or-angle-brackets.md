# An inline link destination with parentheses or angle brackets is read wrong

Status: DONE for the first three cases (the cause was in the Markdown reader, the package ExtendedMarkdown, fixed there at 7128d76 and read
against CommonMark 0.31.2 in 512fe4e; this repository takes it by resolving `main`, `Package.resolved` being untracked here); the fourth case
is OPEN with its cause not found. Found 2026-12-07 while writing the tests of the URI encoding fix (engine main 38938a2, read from the link
annotations of rendered PDFs with the engine's own reader).

## What happened (MEASURED, 11 issues red in `LinkDestinationFormsTests` against ExtendedMarkdown e6e744c, green against 512fe4e)

- `[link](https://example.com/docs/x_(y)/)`: the address ended at the first `)` after the nested one (the `)` and `/` were lost).
- `[link](https://example.com/a\(x\)/)`: the backslashes stayed and the rest was cut.
- `[a link](<https://example.com/x>)`: the address kept its brackets.
- `<https://example.com/a_(b)_c>` alone in a paragraph produced no link annotation at all in the same test (found: none). In ExtendedMarkdown
  this text already parses as a link (test `autolink`, passing before and after), so the cause is not the parser. UNVERIFIED which (the
  renderer's autolink handling, or the test that found it). NOT DONE: find it.

## What is done here

`Tests/MarkdownPDFTests/LinkDestinationFormsTests.swift`: the address read from the annotation by the engine's reader for the five forms, plain
addresses unchanged, text after a link with a balanced pair stays text. The corpus (210 files, all variants) is byte for byte equal between
ExtendedMarkdown e6e744c and 512fe4e: no corpus file holds such a destination.

## Not done

- The fourth case above.
- The cases the Markdown reader reads leniently on purpose (a space outside `<...>`, an unbalanced pair, entities, titles in single quotes or
  parentheses): see `Knowledge/link-destination.md` of ExtendedMarkdown; kept, decision of 2026-12-07: they stay lenient until the owner says
  otherwise (a stricter reading turns today's links into text for every consumer; a red-first change then).
- `Package.resolved` is not tracked in this repository: a clone that resolved earlier keeps the old revision until `swift package update
  ExtendedMarkdown`, and the new tests fail there.
