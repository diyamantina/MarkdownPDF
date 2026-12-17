# The space after a box

The layout keeps one number, `y`. For a line of text it is the baseline, for a box (a table, a code block, a picture) the top edge. After a box
`y` is its bottom edge, and the next block may be text, whose letters rise above its baseline. So what is subtracted after a box is not the gap
that is seen: it is the gap plus the letters above the baseline, 0.75 of the text size by the convention of the line box.

- A fixed number of points is therefore wrong at some size. MEASURED on 2026-12-17: 12 points after a table left 3.75 at a text of 11 points and
  put the letters 3 points over the border at 20. 18 points after a rule left 9.75 and 3, and reached the letters at 24.
- `boxFollowingGap` is the value for a table and a code block: the space below equals the space above, 16.89 points at 11
  (`TableSpacingTests`, `CodeBlockSpacingTests`). Two paragraphs stand 8.64 points apart by the same measure.
- The distance after a rule grows with the text (`RuleSpacingTests`).
- Pictures, charts and diagrams leave 12 points plus the space of a paragraph (`figureTrailingSpacing`). By the numbers the letters reach them at
  about 58 points. UNVERIFIED, not drawn.
