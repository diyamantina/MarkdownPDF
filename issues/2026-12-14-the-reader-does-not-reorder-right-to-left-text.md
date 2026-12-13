---
title: "The reader does not put shaped right-to-left text back in reading order"
state: closed
labels: ["gap"]
created: 2026-12-14
updated: 2026-12-14
---

Arabic and pointed Hebrew are stored as they lie on the page, from the last letter to the first, because other PDF readers
reorder right-to-left text themselves. `MarkdownPDF.Inspect.Reader.text` returned the stored order, so the text copied
through it was reversed. Unpointed Hebrew is stored letter by letter in reading order and came back right.

Fixed: the writer marks such a run `/VisualOrder` and the reader returns reading order. Held by the Arabic and Hebrew rows
of `TextRoundTripTests`.

Not checked: what a viewer's copy gives for these files. Files written before the mark read as they did.
