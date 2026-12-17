---
title: "The second note of one label is lost without a word"
state: closed
labels: [bug, high]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (measured)

When two notes have the same label, `[^4]: First.` and later `[^4]: Second.`, both references lead to the first, and the text of the second is nowhere in the
document. Nothing says so. Seen in a real document with two notes numbered 4 (Swift evolution, proposal 0431): the second one is missing.

Until the later paragraphs of a note belonged to the note, they were drawn in the text, so only the first paragraph was lost. Now the whole note is.

Severity: high. The writer made the mistake, but a text must not disappear in silence.

A note that nothing refers to is not drawn either, and nothing said so. One that only another note refers to is drawn since
`2026-12-17-a-note-that-only-a-note-refers-to-is-not-drawn.md`.

Counted in 12515 documents: two have such notes, both proposals of Swift evolution (0431 and 0483).

## Decided

The first note is drawn, as other readers of Markdown do, and the render says which note it left out.

## Done

`renderWithReport` lists such notes in `Report.lostNotes`: the reason, the label, the source and the position of the note in it, and its first words.
`LostNote.sentence` says it in words. With `undrawnCharacters` set to `.fail` such a note stops the render.

The line in the file is not named: the reader does not keep the lines of its blocks. The first words are there to search for.

A program that calls `render` and not `renderWithReport` hears nothing. `mdpdf` and TileDown must ask for the report and print it, each in its own repository.

## Acceptance

`LostNoteReportTests`: the shape of proposal 0431, notes in quotes and lists, several sources, a note nothing refers to, a document with nothing lost.
