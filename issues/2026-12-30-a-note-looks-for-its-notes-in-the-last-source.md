---
title: A note looks for its notes in the last source
state: closed
labels: [bug, footnotes]
created: 2026-12-30
updated: 2026-12-30
---

Several sources are rendered as one document. A note of the first refers to another note of the first. The notes are drawn after the last source, and the
label was looked up there: `[^m]` was printed, or the number of a note of another source.

- [x] A note is drawn with the labels of its own source.

`PicturesInLinesTests`, "a note takes its pictures and its references from its own source".
