---
title: The reader splits words whose letters are placed one by one
state: closed
labels: [bug, reader]
created: 2026-12-23
updated: 2026-12-23
---

A book made by a printer program of 2003 places its letters singly or in twos and threes. The reader gives `d u ri n g t h e t ra v ers a l.` where the page
says "during the traversal." The letters are right: without white space, the text has the same letters as the reading of the system on 360 of 431 pages.
The other 71 were not looked into.

Likely, UNVERIFIED: the bound in `PDFReadWords`. A letter continues a word when the gap before it is at most 0.1 of the font size. If the widths the file
states for its letters are smaller than the steps between them, each step looks like a gap.

## First step

A file made by hand that places each letter at the step the printer program uses, with the widths of its font. Then decide the bound from the gaps of the
line itself: the steps inside words and those between words are two groups.

## What it was (2026-12-23)

Not the bound, and not the widths. The reader never moved its place after showing a string, so all pieces of a line stood on each other, and it did not
know `Tc`, `Tw`, `Tz` and the numbers of a `TJ`. It does now (`PDFReadContent.text(in:fonts:)`, tests in `PDFReaderTextPlacementTests`).

The same book again: 99020 words cut at white space, 98932 in the reading of the system. Most of the lines that differ are dots of the contents, which the
system joins to the word before them, and single signs such as `_` and quotation marks, which it splits off. The remaining differences were not gone
through one by one.
