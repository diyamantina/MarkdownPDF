---
title: A picture within a line is not drawn
state: closed
labels: [enhancement, images]
created: 2026-12-30
updated: 2026-12-30
---

A sign of a formula, a flag or a key is often a small picture between words. `[Image: ...]` is printed for it, in a line, a heading and a cell.

- [x] It is drawn within the line, on the line of the letters, and no higher than the line allows.
- [x] Its words are the alternate text in a tagged PDF.

Held by `PicturesInLinesTests`. A pixel is a point, up to 1.15 times the size of the letters; what is higher is made lower with its shape kept, so no line
moves. A photograph within a line is therefore small: one that is to be seen stands in a paragraph of its own. What a quotation, a list or a table of a note
holds is set as words only, and a picture there is reported.
