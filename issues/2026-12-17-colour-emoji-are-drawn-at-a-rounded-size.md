---
title: "Colour emoji are drawn at a rounded size, up to several percent off"
state: closed
labels: ["bug"]
created: 2026-12-17
updated: 2026-12-17
---

## What happens

`drawOutline` in `PDFPageCanvas` places the layers of a colour emoji with a matrix whose scale is the text size divided by
the units per em of the font. `pdfNumber` writes three decimals, so the scale is rounded before it is used.

DERIVED: at 11 points, a font of 1024 units asks for 0.010742 and gets 0.011, 2.4 percent too large; one of 2048 units asks
for 0.005371 and gets 0.005, 6.9 percent too small. The advance is not rounded this way, so the emoji and its room disagree.

MEASURED on the same function with a tall bracket of a formula: at a scale of 0.0109 it came out 1 percent too tall on a
drawn page. Brackets now pass their points already scaled. The size of an emoji on a page was not measured.

## What mends it

Scale the points before they are written, as `PDFMathGlyphs.segments(of:)` does, and leave the matrix to the place only.
The bytes of every document with a colour emoji change, so a drawn page is looked at before it lands.

## Mended, 2026-12-17

The points are scaled before they are written, for every caller. `EmojiSizeTests` holds each drawn point against the face, at 8, 11
and 24 points; before, a point was up to 0.54 points off. A drawn page was looked at before and after. The test page grew from 557.4 to
557.8 KB, compressed from 314.3 to 317.2 KB, because the coordinates now have decimals.

## Acceptance

The height of a drawn emoji layer is its height in the font times the size over the units per em, within the three decimals
of one coordinate, at sizes of 8, 11 and 24 points.
