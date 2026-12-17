---
title: "A TrueType subset carries tables no PDF reader uses"
state: open
labels: ["enhancement"]
created: 2026-12-17
updated: 2026-12-17
---

## What happens

`TrueTypeFontSubsetter.subsetTables` starts from a copy of every table of the font and replaces the ones it rebuilds: `glyf`,
`loca`, `hmtx`, `hhea`, `maxp`, `head`, `cmap` and `name`. Everything else goes into the file as it was: the layout tables
(`GSUB`, `GPOS`, `GDEF`), kerning, and the colour tables of the emoji face.

MEASURED on 2026-12-17, not compressed:

| Page | Size |
|---|---:|
| an article of TileDown with one line of text, DejaVu | 285 KB |
| a page of mdpdf with a heading, two lines, a formula and one emoji | 536.7 KB |

How much of it each table takes was not measured.

The copied tables are also wrong in the subset: they name glyphs by their old numbers, and the subset gives them new ones.

## What mends it

Keep only what PDF 32000-1, 9.9 names for a TrueType program under a composite font, and the instructions of the glyphs (`cvt `,
`fpgm`, `prep`). Read the section before the list is written.

## Acceptance

The sizes above fall by the size of the tables left out, the drawn pages are the same pictures, the reader gives the same text,
and the checks of the written files pass.
