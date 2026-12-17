---
title: "A note that only another note refers to is not drawn"
state: closed
labels: [bug]
created: 2026-12-17
updated: 2026-12-17
---

## What happened (reproduced)

`Text.[^b]`, `[^b]: See.[^a]`, `[^a]: Alone.`: the note a was on no page, and its reference in the note b had no number. Found by the report of lost notes in a
real document, Swift evolution 0431.

## Done

The notes are read for references as well. A note that only a note refers to comes after the others. Held by `LostNoteReportTests`.
