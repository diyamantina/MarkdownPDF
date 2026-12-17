---
title: "The box of a task says nothing to a screen reader"
state: closed
labels: [accessibility]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (reproduced)

`- [x] done` and `- [ ] open` are drawn with a checked and an empty box, nested ones too: looked at on a drawn page, they are right. The box
is a drawing. In the file made by `mdpdf` with its defaults there is no `/Alt` and no `/ActualText` for it, and the text taken from the page is
`done` and `open`: the two read the same.

## Not checked

A tagged PDF (the article PDFs of a site are tagged): whether the box is an artifact there, and what its list label holds.

## Expected

In a tagged PDF the label of the list item says the state, and the text taken from a page tells a done task from an open one.

## Severity

Medium for a document with tasks: the state is the content.

## What was found (read in the code)

In a tagged PDF the box stood in the label of the item as marked content, not as an artifact, and the label had no text of any kind. A
numbered task, `1. [x] one`, lost its box on the page as well: only the number was drawn.

## What mended it

Under the box stands the text `[x]` or `[ ]`, which paints nothing. The reader of this library and PDFKit both find it: `[x] done`,
`[ ] open`. In a tagged PDF the label also has the state as its alternative text, "done" or "not done". A numbered task shows its number and
then its box, and its label says both. Tests: `PDFTaskBoxTests`.

Not checked: how a screen reader speaks it, by ear. The two words are English in a document of any language. A face without brackets, and a
conforming file with no embedded face, have the box and the words of the label but not the text.
