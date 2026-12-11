---
title: "A formula in a callout, cta, hero or cards tile is printed as its source"
state: open
labels: [bug, tiles, math]
created: 2026-12-11
updated: 2026-12-11
---

## What happens

With math typesetting on, `$...$` in the text of a `callout`, `cta`, `hero` or `cards` tile is drawn as the typed source, dollar signs and commands included. The same formula in a paragraph is typeset. A document whose only formula is inside such a tile embeds no `latinmodern-math` at all.

## What should happen

Inline math in the text of a tile is typeset as it is in a paragraph.

## How to see it

Reproduced with `mdpdf` 0.5.0, at main 36e1eae.

    ```tile callout
    title: Calloutheading
    body: Callout $\sum_{i} x_i \le \alpha$ end.
    ```

`mdpdf --math tile.md -o tile.pdf` draws the line `Callout $\sum{i} xi \le \alpha$ end.` (as extracted) and `mdpdf inspect tile.pdf` lists no `latinmodern-math`. The same formula in a paragraph extracts as `∑i xi ≤ α` and the face is embedded. The same was seen for the `body` line of `cta`, `hero` and `cards`. With a formula in a paragraph and another in a callout of one document, the first is typeset and the second is not.

## Cause

Read in the source:

- `panelLines` in `Sources/MarkdownPDF/MarkdownPDFRenderer.swift` (line 6311) parses tile text with `ExtendedMarkdown.Core.InlineParser()`. Its default options have math typesetting off, so the dollar signs stay text. All four tiles take their text through this function.
- `Sources/MarkdownPDF/MarkdownDocumentMath.swift` counts a code block as holding no formula, and a tile is a fenced block. So a document with formulas only in tiles does not load the math face.

Mending the first without the second would leave such a document without a face to draw with.

## Severity

Medium: published pages show TeX source in place of a formula, with no warning.

## Not checked

The title, eyebrow and badge lines were not rendered on their own (they take the same function). The `pill`, `timeline` and `kpi` tiles and display math `$$...$$` were not tried.

Related: `2026-12-10-the-text-of-boxed-tiles-is-hidden-from-a-screen-reader.md` (the same tiles; a typeset formula there also needs its own `Formula` element) and `90-formula-tagging-cites-the-wrong-pdf-ua-clause-and-formulas-drawn-as-te.md`.
