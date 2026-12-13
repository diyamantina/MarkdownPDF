# Right-to-left text in the written file

MEASURED by `TextRoundTripTests`, 2026-12-14.

- Arabic and pointed Hebrew are shaped as a whole run and stored as they lie on the page, last letter first. This is on
  purpose: PDF readers reorder right-to-left text themselves, so a replacement text in reading order would come out
  reversed there (`HebrewShaperTests` pins the order of the `/ActualText` of a composed cluster).
- Unpointed Hebrew is stored one letter at a time, in reading order, each placed to the left of the one before.
- A reader that joins letters only rightward puts a space after every such letter. The library's reader joins a
  right-to-left letter that ends where the word starts.
- The library's reader does not reorder, so it returns the shaped runs reversed (an open gap, in `issues/`).

UNVERIFIED: what a particular viewer gives when this text is copied.
