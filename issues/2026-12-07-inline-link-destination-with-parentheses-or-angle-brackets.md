# An inline link destination with parentheses or angle brackets is read wrong

Status: OPEN. Found 2026-12-07 while writing the tests of the URI encoding fix (engine main 38938a2, read from the link annotations of rendered PDFs
with the engine's own reader; MEASURED, not yet a test).

## What happens (MEASURED)

- `[link](https://example.com/docs/blog/café%20(x)/)`: a balanced pair of parentheses in the destination is allowed by CommonMark; the
  annotation's address is `https://example.com/docs/blog/café%20(x`: it ends at the first `)` after the nested one (the `)` and `/` are lost).
- `[link](https://example.com/docs/blog/café%20\(x\)/)`: with escaped parentheses the address is `https://example.com/docs/blog/café%20\(x\`:
  the backslashes stay and the rest is cut.
- `[a link](<https://example.com/x>)`: a destination in angle brackets keeps its brackets: the annotation's address is `<https://example.com/x>`
  (CommonMark: the destination is the text inside the brackets). Written twice, one annotation per word of the link text, as for any link.
- `<https://example.com/a_(b)_c>` alone in a paragraph produced no link annotation at all in the same test (found: none); the TileDown report
  has an autolink of that kind that does produce one in their build, so the cause may be the extended Markdown package they use. UNVERIFIED.

## Not done

Each of the four: the cause in the parser, a test with the engine's reader as the oracle (the address read from the annotation), and the fix;
ASCII addresses without these characters must stay byte for byte unchanged (the corpus run).
