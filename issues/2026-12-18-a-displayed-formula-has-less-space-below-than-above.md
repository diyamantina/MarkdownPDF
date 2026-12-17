---
title: "A displayed formula has less space below it than above it"
state: open
labels: ["look"]
created: 2026-12-18
updated: 2026-12-18
---

## What happens

The paragraph after a displayed formula almost touches it, while the paragraph before it stands well apart. Seen on a page of TileDown's browser fixture
`code-and-middle`, drawn at 110 dots per inch: [picture](2026-12-18-a-displayed-formula-has-less-space-below-than-above.png).

From the code (`MarkdownPDF.Render.Options.Theme+Elements.swift`, text of 11 points): above the formula stand the 6 points a paragraph leaves after itself
and the 0.45 × 11 = 4.95 points of the formula, 10.95 points in all; below it only the formula's 0.55 × 11 = 6.05 points, because the next paragraph adds
nothing before itself. UNVERIFIED how much of the look the depth of the lowest ink adds; not measured on the page.

## Wanted

The same space above and below a displayed formula, as plain TeX has (`\abovedisplayskip` and `\belowdisplayskip`, both 12 points with stretch, in
`plain.tex`; to be cited from the source before it is used).

## Care

It changes the length of every page with a formula. The count of pages over the documents with formulas, and a picture before and after, go to the owner
before it is the default: the look of formulas waits for the owner's eye.
