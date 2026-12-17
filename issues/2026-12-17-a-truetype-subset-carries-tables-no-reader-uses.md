---
title: "A TrueType subset carries tables no PDF reader uses"
state: closed
labels: ["enhancement"]
created: 2026-12-17
updated: 2026-12-17
---

## What happened

`TrueTypeFontSubsetter.subsetTables` started from a copy of every table of the font and replaced the ones it rebuilt. Everything else
went into the file as it was: the layout tables, kerning, names, and the colour tables of the emoji face. The copied tables were also
wrong in the subset: they name glyphs by their old numbers, and the subset gives them new ones.

MEASURED on 2026-12-17, in bytes:

| Subset | Whole | What it was made of |
|---|---:|---|
| DejaVu Sans, six characters | 146272 | `post` 62052, `GPOS` 40586, `kern` 16380, `name` 15579, `GSUB` 5598, `MATH` 1598, `prep` 1384, `glyf` 1008, `GDEF` 660, `cvt ` 510, `fpgm` 171, eight more 450 |
| Twemoji, one emoji | 236464 | `COLR` 197744, `GSUB` 33302, `CPAL` 4578, `name` 234, `glyf` 66, eight more 310 |

## What mended it

The subset holds `head`, `hhea`, `hmtx`, `maxp`, `loca`, `glyf`, and `cvt `, `fpgm` and `prep` where the font has them. DOCUMENTED (PDF
32000-1, 9.9): these nine shall be present if the font has them, and under a CIDFont a `cmap` is not needed and shall not be present.

| Page, not compressed | Before | After |
|---|---:|---:|
| one line of text | 148831 | 5941 |
| one line with an emoji | 396252 | 17193 |
| a heading, text, a formula and an emoji | 536661 | 30006 |
| four faces, accents, Arabic, Hebrew, three emoji, a formula, a table | 733464 | 70091 |
| the faces and scripts of that page, as PDF/UA-1 and PDF/A-2a | 473.1 KB | 46.1 KB |

Held by `TrueTypeFontSubsetterTests.tablesOfTheStandard` and by `PDFSubsetGlyphCheck`, which reads the tables of every file the corpus
tests write. Seven pages with such a font were drawn before and after at 300 dpi by two readers that share no code, the interpreter of PureDraw and Core
Graphics: every pixel is the same, and so is the text PDFKit reads.

`ColorEmojiTests.contentStream` counted lines with a lone `f` in the whole file and found them in the bytes of the font by accident. It
now counts the fills of the page: six for the rocket.

## Not seen

No reader outside these two has opened such a file. Before a release a page with each kind of font (TrueType and CFF) is opened in one
and looked at by eye.
