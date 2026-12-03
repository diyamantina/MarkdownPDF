---
title: "A vector or hat inside a sentence prints as its spoken form"
state: open
labels: ["bug"]
created: 2026-12-03
updated: 2026-12-03
---

Searched: the titles of the files in `issues/`, and their text for accent and inline matrix. Related:
`90-formula-tagging-cites-the-wrong-pdf-ua-clause-and-formulas-drawn-as-te.md` (the structure of such a formula, not
what it looks like).

## What happens

`the vector $\vec{v}$ and $\vec{F} = m \vec{a}$` inside a sentence prints as `vec(v)` and `vec(F) = m vec(a)`. The same
formulas between `$$` are drawn with the accent over the letter.

## What should happen

The accent is drawn over the letter inside a sentence too.

## Evidence

Reproduced at `b96085ac` through a TileDown page built with `articlePDF: true`, and seen on the page drawn with
`pdfpage`. Read: `inlineMathRuns` in `MarkdownPDFRenderer.swift` writes `.accent`, `.matrix` and `.scaledDelimiter` as
the linearized text.

Severity: a reader sees a word and brackets in running text where a formula was written.

Not checked: `\hat`, `\tilde` and matrices on a drawn page.
