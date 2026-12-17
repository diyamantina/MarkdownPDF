# Numbers in page content keep three decimals

- MEASURED 2026-12-17: `pdfNumber` writes every number with three decimals, the numbers of a matrix too. A matrix that scales font
  units to points has a scale near 0.01, so it keeps two digits: 0.0109 became 0.011, and a tall bracket came out 1 percent
  too tall on the page.
- Scale the points before they are written and let the matrix carry only the place, as `PDFMathGlyphs.segments(of:)` does.
  Then the error is at most half a thousandth of a point for each coordinate. Held by `MathTallBracketTests`.
- Colour emoji went through the rounded scale too, and a point was up to 0.54 points off at 24 points. `drawOutline` now scales the points
  itself, for every caller. Held by `EmojiSizeTests`.

## Text under a drawn shape

- MEASURED 2026-12-17: the system's PDF reader orders text by its place on the page. The invisible character under a drawn
  bracket was read on a line of its own while it stood at the foot of the bracket. `drawMathGlyph` puts it on the
  baseline of the formula. Our own reader gives the text of the formula element and does not depend on the place.
