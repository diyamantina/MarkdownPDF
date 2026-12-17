---
title: "A page with one formula carries the whole math font"
state: open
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
