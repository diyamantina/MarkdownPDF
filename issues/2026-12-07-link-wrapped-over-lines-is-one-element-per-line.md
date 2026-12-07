# A link that wraps over lines is one Link element per line, not one element for the whole link

Status: OPEN. Left open by the slice that made links `Link` structure elements (branch `link-structure`, 2026-12-07). Read from ISO 32000-1:2008,
14.8.4.4.2 (the text is quoted in no file; the reading is in the reading record).

## What happens (MEASURED, `LinkStructureTests.wrappedLink`)

A link whose text wraps is written as one `Link` element for each line it occupies, each with one object reference to one link annotation over that
line. The addresses are the same.

## What the standard says (DOCUMENTED, ISO 32000-1, 14.8.4.4.2)

When a Link element describes a span of text that wraps from the end of one line to the beginning of another, the element "shall include a single
object reference" to the link annotation, and the annotation "shall use the QuadPoint entry to denote the active areas on the page". Several
annotations under one Link are deprecated since PDF 1.7.

## Not done

- One `Link` element kept open across the lines of a wrapped link, with its marked content on each line.
- One annotation with `/QuadPoints` (8 numbers for each line) and a `/Rect` that bounds them.
- A link that crosses a page break: the annotations are on two pages, and one annotation cannot be on two; the standard's answer is not read.
- The reading order and the existing output of untagged documents must stay as they are (corpus run).
- A sharper proof that the tagged writer and the reader recursion need the big wasm stack: a tagged input without links against one with
  links, run at a stack between 65536 and 16777216 bytes (the 64 KiB control fails every input but one, so it does not isolate them). Not run.
