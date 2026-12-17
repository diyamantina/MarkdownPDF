---
title: "A fraction or a root in a link is not part of the link"
state: closed
labels: ["bug", "accessibility"]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (reproduced at a1786ec)

```
See [the half $\frac{a}{b}$ of it](https://example.com) here, and [$\sqrt{x}$](https://example.com/root).
```

`mdpdf --tagged`, then `mdpdf inspect`: "links: 2 rectangles". They lie over "the half" and over "of it". The fraction between them cannot be
pressed, and the second link, which holds nothing but a root, is no link at all: its address is nowhere in the PDF. In the tagged document the
fraction splits the link into two `Link` elements. A formula drawn as text, `$x^2$`, is part of its link.

## Cause

A link rectangle is made where a piece of text is drawn. A part of a formula that is laid out as a box (fraction, root, accent, frame, colour,
growing brackets) is drawn on another path, which makes none, and the structure takes such a piece out of the link to match.

## Done looks like

One link over all its pieces on a line, the box with its own height, and one `Link` element that holds the `Formula`. Tests for a link of only a
box, a box first, in the middle and last, a link over two lines that breaks at the box, tagged and untagged.

## Done, 2026-12-17

A box makes a link rectangle of its own size, at least that of a text beside it, and stays inside the `Link` element. `PDFFormulaInLinkTests`:
nine labels, tagged and untagged, without a hole from the first to the last point of the link; a link that wraps around a fraction is one
element with one annotation. Not tried with a screen reader.
