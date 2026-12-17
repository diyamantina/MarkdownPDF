---
title: "The second note of one label is lost without a word"
state: open
labels: [bug]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (measured)

When two notes have the same label, `[^4]: First.` and later `[^4]: Second.`, both references lead to the first, and the text of the second is nowhere in the
document. Nothing says so. Seen in a real document with two notes numbered 4 (Swift evolution, proposal 0431): the second one is missing.

Until the later paragraphs of a note belonged to the note, they were drawn in the text, so only the first paragraph was lost. Now the whole note is.

Severity: medium. The writer made the mistake, but a text that disappears should be said.

## Wanted

Decide: either the second note is drawn too, with a number of its own, or the render says which label is used twice. Other readers of Markdown take the first
and are silent.

## Acceptance

A test with two notes of one label: no word of the source is missing, or the missing one is named in what the render reports.
