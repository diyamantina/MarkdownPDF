# Right-to-left text in the written file

MEASURED by `TextRoundTripTests`, 2026-12-14.

- Arabic and pointed Hebrew are shaped as a whole run and stored as they lie on the page, last letter first. This is on
  purpose: PDF readers reorder right-to-left text themselves, so a replacement text in reading order would come out
  reversed there (`HebrewShaperTests` pins the order of the `/ActualText` of a composed cluster).
- Unpointed Hebrew is stored one letter at a time, in reading order, each placed to the left of the one before.
- A reader that joins letters only rightward puts a space after every such letter. The library's reader joins a
  right-to-left letter that ends where the word starts.
- The writer wraps a shaped right-to-left run in `/VisualOrder BMC ... EMC`, a tag of this library. The reader turns
  round what is inside: the codes by their character map entries (a ligature's entry is already in reading order), an
  `/ActualText` by its scalars. Without the mark the order cannot be told from the positions: a mark is placed by its
  own moves.
- Hebrew points come back in the order the shaper draws them, canonically equivalent to the source.

MEASURED with PDFKit on macOS: its text of a right-to-left page is the same with and without `/VisualOrder`
(`VisualOrderPDFKitTests`). It gives plain Arabic as the source and pointed Hebrew canonically equivalent, but moves a
number that follows Arabic (an open gap, in `issues/`).

UNVERIFIED: what other viewers give when this text is copied.
