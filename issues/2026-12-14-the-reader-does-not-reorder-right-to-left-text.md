---
title: "The reader does not put shaped right-to-left text back in reading order"
state: open
labels: ["gap"]
created: 2026-12-14
updated: 2026-12-14
---

Arabic and pointed Hebrew are stored as they lie on the page, from the last letter to the first, because other PDF readers
reorder right-to-left text themselves. `MarkdownPDF.Inspect.Reader.text` returns the stored order, so the text copied
through it is reversed. Unpointed Hebrew is stored letter by letter in reading order and comes back right.

Expected: the reader returns reading order. Reproduced by the rows marked `drawnOrder` in `TextRoundTripTests`.

Severity: medium, the reader only; the written file is as designed. Not checked: what a viewer's copy gives for these files.
