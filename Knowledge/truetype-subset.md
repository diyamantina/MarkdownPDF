# The subset of a TrueType font

- DOCUMENTED (PDF 32000-1, 9.9): a TrueType program in a PDF has `head`, `hhea`, `loca`, `maxp`, `cvt `, `prep`, `glyf`, `hmtx` and
  `fpgm` if the font has them. Under a CIDFont the `cmap` is not needed and shall not be present: the font dictionary names the glyph.
  Held by `TrueTypeFontSubsetterTests.tablesOfTheStandard` and, for every written file, by `PDFSubsetGlyphCheck`.
- MEASURED 2026-12-17: the tables a PDF does not need were nearly all of the subset. Six characters of DejaVu Sans: 146272 bytes, of which
  `post` 62052, `GPOS` 40586, `kern` 16380, `name` 15579, and 1008 of outlines. One emoji of Twemoji: 236464, of which `COLR` 197744.
- The layout and colour tables name glyphs by number. A subset that renumbers its glyphs and copies those tables holds wrong data.
- `cvt `, `fpgm` and `prep` are read by the instructions of the glyphs and go over unchanged.
- MEASURED 2026-12-17: Core Graphics and the interpreter of PureDraw draw such a program without `cmap`, `name`, `post` and `OS/2`. No
  other reader was seen.
- A test that looks for a short text in the bytes of a whole PDF can find it in a font. Such a test was green for the wrong reason until
  the font shrank. Look in the page content.
