---
title: "The box of a task says nothing to a screen reader"
state: open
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
