# A link that wraps over lines is one Link element per line, not one element for the whole link

Status: CLOSED 2026-12-11: on main and released in 0.20.0 for a link that wraps within a page (`LinkStructureTests` passed on 2026-12-11). A
link that crosses a page break stays one element for each page, a stated limit (below). Left open by the slice that made links `Link` structure elements (2026-12-07). Read from ISO 32000-1:2008,
14.8.4.4.2 and Table 173 (the reading is in the reading record).

## What happened (MEASURED, `LinkStructureTests.wrappedLink` before the change)

A link whose text wraps was written as one `Link` element for each line it occupies, each with one object reference to one link annotation over
that line (8 issues red before the change, 36 tests green after).

## What the standard says (DOCUMENTED, ISO 32000-1, 14.8.4.4.2 and Table 173)

When a Link element describes a span of text that wraps from the end of one line to the beginning of another, the element "shall include a single
object reference" to the link annotation, and the annotation "shall use the QuadPoint entry to denote the active areas on the page". Several
annotations under one Link are deprecated since PDF 1.7. `/QuadPoints` is eight numbers for each quadrilateral, counterclockwise, the bottom
edge being the line from the first point to the second; the entry is ignored when a coordinate lies outside `/Rect`.

## What is done

- A line that ends inside a link leaves the `Link` element open (`Layout.suspendedLink`); the next line goes on with it when it begins with the same
  address, below the previous line, on the same page. Anything else that touches the structure tree ends it first, so a link never swallows
  other content.
- The annotation of the first line is kept; each later line adds one quadrilateral (lower left, lower right, upper right, upper left) to its
  `/QuadPoints` and widens `/Rect` to bound them all. The element holds one object reference.
- Untagged documents are untouched (one annotation for each run, as before); the 207 corpus files that hold no wrapped link in their tagged
  form, and every untagged one, are byte for byte unchanged. Three tagged renders change (the changelog, the readme and the A4 manuscript
  fixture), all of them because a link wraps in them.
- The reader gives the numbers back (`Link.quadPoints`, `AnnotationReference.quadPoints`).
- Tests: one element and one annotation with eight numbers for each line (the key is the page text read back as lines); the rectangle bounds each
  quadrilateral and each is counterclockwise from the lower left; a link inside running text; two links and a list item; the structure check
  passes; a link across a page break.

## Not done

- A link that crosses a page break: one annotation cannot be on two pages, so it is one `Link` element for each page (tested as that).
  What the standard says (DOCUMENTED, ISO 32000-1, 14.8.4.4.2, document pages 589 to 590 of the file, read 2026-12-07): nothing. The clause
  speaks only of a span that "wraps from the end of one line to the beginning of another" (one object reference, `/QuadPoints`), and its
  NOTE 2 deprecates enclosing several link annotations in one Link element since PDF 1.7. A span over a page break is not mentioned there,
  so one `Link` element for each page, each with one object reference, is the form that avoids the deprecated one; it is a choice, not a
  requirement the standard states.
- How a viewer draws or activates a link annotation with `/QuadPoints` was not tried in any viewer (UNVERIFIED): only the file and the engine's
  own reader were checked. The numbers follow the order the text of Table 173 gives; common viewers are said to write another order, not
  checked here.
- A sharper proof that the tagged writer and the reader recursion need the big wasm stack: a tagged input without links against one with
  links, run at a stack between 65536 and 16777216 bytes (the 64 KiB control fails every input but one, so it does not isolate them). Not run.
- A link in a table cell (first and second column) and in a heading that wraps is tested: one element, one annotation, at least two
  quadrilaterals, text order equal to the untagged file, structure check clean. Seen red against the old writer (MEASURED, 2026-12-07: a
  local-only checkout of the three tests and the reader on top of the parent of the fix, a targeted run, then deleted): the heading test
  failed `links.count == 1` and the `/QuadPoints` count (2 issues), and both table-cell cases failed (4 issues in all).
