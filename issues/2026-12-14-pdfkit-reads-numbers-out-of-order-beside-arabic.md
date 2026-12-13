---
title: "PDFKit gives numbers beside Arabic in another place than the source has them"
state: open
labels: ["gap"]
created: 2026-12-14
updated: 2026-12-14
---

What Preview and VoiceOver read through differs from the source when a number follows Arabic. Reproduced with
`PDFDocument.string` on macOS, DejaVu fonts, not tagged:

- source "abc", an Arabic word, "123 def": the number comes back before the Arabic word;
- source a pointed Arabic word, a space, Arabic-Indic digits: the digits come first, on a line of their own.

Plain Arabic and the lam-alef ligature come back as the source; pointed Hebrew comes back canonically equivalent. The same
with and without the `/VisualOrder` mark (`VisualOrderPDFKitTests`), so it is not new with the mark. The library's own reader
gives the source.

Expected: the source order. Suspected cause, not verified: a number after Arabic is drawn to the left of it, and PDFKit reads
the positions. Not checked: the drawn page by eye, the tagged profile for this, a fix such as `/ActualText` over the line.

Severity: medium, copied and spoken text of mixed lines is in the wrong order.
