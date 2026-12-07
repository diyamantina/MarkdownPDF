# An autolink alone on a line is drawn as raw text and has no link annotation

Status: DONE in the Markdown reader (package ExtendedMarkdown, `Knowledge/html-block.md` there; this repository takes it by resolving `main`);
the test `AutolinkAnnotationTests` here is red with 10 issues against the old reader and green against the new one (2026-12-07). The text
below is the record of the finding. Found 2026-12-07 while looking for the cause of the fourth case of
`2026-12-07-inline-link-destination-with-parentheses-or-angle-brackets.md` (which said the case was about parentheses: it is not).

## What happens (MEASURED, `AutolinkAnnotationTests`, targeted run, 10 issues)

`<https://example.com/a>` alone in a paragraph produces NO link annotation in the PDF. The same holds for the five addresses tried
(`https://example.com/a`, `a_b`, `a_b_c`, `a_(b)_c`, `a(b)`): so it has nothing to do with parentheses or underscores. The same autolink inside a
sentence (`See <https://example.com/a> for more.`) is a link (2 cases, passing). The reader of the file is the oracle (`PDFDocumentReader.links`).

## Cause (READ in the code, not yet shown by a test: UNVERIFIED)

`ExtendedMarkdown.Core.BlockParser.parseHTMLBlock` takes every line that starts with `<` and ends with `>` as an HTML block. A line that holds
only an autolink is such a line. MarkdownPDF draws an HTML block as one plain text run (`MarkdownPDFRenderer`, case `.html`, with no
`linkDestination`), so the address is printed as text, brackets included, and nothing can be clicked. CommonMark 0.31.2 (section 4.6, HTML
blocks: the start condition for a line holding a complete tag) does not make `<https://...>` an HTML block, because `https:` is not a tag name:
it is an autolink (section 6.5). Neither section was read for this note: UNVERIFIED.

## Shapes (MEASURED 2026-12-07, `AutolinkAnnotationTests`, one targeted run, 13 shapes + 5 address forms)

- FAIL (no annotation): an autolink alone in a paragraph (all five address forms, also `mailto:`), alone in a bullet item, alone in a numbered
  item, alone in a quote, and as the FIRST line of a longer paragraph (`<https://...>` then a line of text: 10 issues in all).
- PASS: an autolink in a sentence, in a table cell, in a heading; every inline link `[text](url)` alone in a paragraph, a bullet item, a quote,
  a table cell and a heading.

So the loss is an autolink on a line of its own, at the start of a paragraph, a list item or a quote. CORRECTION of 2026-12-07: an earlier
note of this work said the first-line shape passed; that was a mistake of the search over the run log (the shape's text has a line break), not a
measurement. It fails, as the reading below says.

## What orca asked to find out (reading, before the measurement)

Other shapes that may use the same path. READ in `BlockParser.parseBlocks` (order: code fence, heading, quote, footnote, display math, table,
lists, thematic break, page break, HTML block, paragraph): a list item, a quote and a footnote body are parsed by a nested `BlockParser`, which
runs the same `parseHTMLBlock`, so `- <https://...>` and `> <https://...>` are expected to fail the same way; a heading and a table cell are
read as inline text, and an inline link starts with `[`, so those are expected to pass. Also, the HTML block runs to the next blank line, so
`<https://...>` as the FIRST line of a longer paragraph swallows the following lines as raw text too. All of this is expectation from reading:
the test `AutolinkAnnotationTests.shapes` (13 shapes, one argument each) is written and has not been run yet (no test process was allowed
at the time of writing).

## Not done

- The test over all shapes; the fix (it is in the block parser of ExtendedMarkdown, outside the permit given for the destination defect: a new
  permit is needed); the two CommonMark sections read.
