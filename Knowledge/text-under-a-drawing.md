# Text under a drawing

Some signs are drawn as shapes and still mean text: the box of a task, a tall bracket joined from pieces, a colour emoji.

- An `/ActualText` span is not enough: PDFKit, and so Preview, does not read it (noted at `ColorEmojiFont` when the emoji were built). Text
  painted in render mode 3 (`3 Tr`, ISO 32000-1, 9.3.6) is found by PDFKit and by the reader of this library. MEASURED 2026-12-17 on macOS
  for the box of a task, with and without an embedded face: `PDFTaskBoxTests`.
- The text stands on the baseline of its line and begins where the marker begins. A reader that orders text by its place then puts it in its
  place. `0 Tr` follows at once, so the text after it is painted.
- The state of a task is written `[x]` and `[ ]`: characters nearly every face has, the same in every language, and what Markdown says.
- In a tagged PDF the label also has alternative text in words. How a screen reader speaks the two together is UNVERIFIED.
