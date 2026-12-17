---
title: "A page with one formula carries the whole math font"
state: closed
labels: ["enhancement"]
created: 2026-12-17
updated: 2026-12-17
---

## What happens

Since formulas are drawn with the bundled Latin Modern Math, every PDF with a typeset formula holds the whole font. The
face is a name-keyed CFF, and only TrueType and CID-keyed CFF faces are cut down to the glyphs in use.

MEASURED on 2026-12-17 with mdpdf and `A = x + 1` as the only content:

| Built from | Font | Size |
|---|---|---:|
| mdpdf 0.5.0 (library 0.19.0) | Helvetica, not embedded | 1.6 KB |
| mdpdf at its main `accf805`, library `08e0723` | `latinmodern-math`, whole | 736.5 KB |
| library `3de1399`, with the tall brackets | `latinmodern-math`, whole | 736.5 KB |
| the same with `--compress` | `latinmodern-math`, whole | 547.9 KB |

The tall brackets do not change it. mdpdf 0.5.0 is the last release without it, so people who install the next one see
their files with formulas grow by this much.

## What mends it

A subset of a name-keyed CFF: the used glyphs' charstrings and the subroutines they call, with the glyph numbers kept, so
that the page content does not change. The subsetter for CID-keyed faces has most of the parts. Until then the changelog
of a release names the size.

## Acceptance

The page above is a small part of its size today, the drawn page is the same picture, and the library's own reader gives the
same text. The written-file check compares the glyphs in the subset with those the pages show, as it does for the others.

## Mended, 2026-12-17

The subset is a CID-keyed program in which the CID of a glyph is its number in the font, the code the pages show already.

MEASURED with mdpdf on five pages, before and after: the pictures at 300 dpi are the same in every pixel, the reader gives the
same text, and only the name of the font differs (it has its subset prefix). The pictures were drawn by the interpreter of PureDraw.
Afterwards Core Graphics drew eight pages, with this change and the nine tables of a TrueType subset in place, and each is the same in
every pixel as before the two. The text was read by PDFKit. No other reader was seen: before a release a page is opened in one and looked at by eye.

| Page | Before | After | After, compressed |
|---|---:|---:|---:|
| `A = x + 1` | 736.5 KB | 3.5 KB | 3.4 KB |
| a joined bracket of four rows and a fraction | 737.5 KB | 4.6 KB | 3.8 KB |
| the same with text and one emoji | 1.3 MB | 536.7 KB | 305.7 KB |

- The parts of a joined bracket are drawn as paths and are not in the font. Its ordinary character is, because it carries the text.
- What is refused, so that the font goes out whole: a glyph with arithmetic, a glyph built from two others, a call the font cannot
  answer, more than ten calls deep, a glyph longer than the 65535 bytes of the format once its subroutines are in line; a font with
  a `FontMatrix` of its own, with stroked glyphs or with glyphs in the older language of Type 1; and a subset that would not be
  smaller than the font.
- Held by `CFFNameKeyedSubsetTests`: all glyphs of the bundled face against the outline reader of MathTypeset, widths and hints,
  nested local and global subroutines, damaged programs, several pages, and the font that goes out whole.
- Permission: the licence in the repository (GUST Font License, which is the LaTeX Project Public License 1.3c) allows changed
  versions, and asks for another name without requiring one. The subset has one, by its prefix. The font itself sets no bit
  against subsetting; a font that does is refused when it is read.
