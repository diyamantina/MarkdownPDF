---
title: The reader refuses a page that uses the line operators
state: closed
labels: [bug, reader]
created: 2026-12-23
updated: 2026-12-23
---

`T*`, `'` and `"` ended the reading of the whole file with "unsupported", and `TL`, which says how far they go down, was passed over without a word. Many programs
write text with them, so such a file could not be read at all.

## Mended (2026-12-23)

ISO 32000-1, 9.4.2 and 9.4.3: `T*` goes to the start of the next line, down by the leading; `'` does that and shows a string; `"` sets the word and the character
spacing first. `TL` sets the leading, `TD` sets it to the step it takes, and `q` and `Q` keep it. Held by `PDFReaderTextPlacementTests`.

Still passed over without a word: `Ts` (rise), the scale and slant of `Tm`, and `cm`. A page drawn under a `cm` gives its places in the space of the drawing and
not of the page.
