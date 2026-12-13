---
number: 70
title: "Text extraction round trip: what is drawn is what the reader extracts"
state: open
labels: ["before-1.0", "enhancement"]
assignees: []
created: 2026-11-24T11:03:24+01:00
updated: 2026-11-24T12:19:19+01:00
host: https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/70
synced: 2026-11-24T12:19:19+01:00 50e056015a5a
neutralized: 2
---

## What

For each script and for emoji, render a text, read it back with the library's reader and compare with the source text: Latin with accents, Greek, Cyrillic, Arabic (logical order), Hebrew, Devanagari if supported, CJK, vertical text, emoji sequences, ligatures, soft hyphens, combining marks. State the relation exactly (equal after the documented normalisation) and list each case as equal, intentionally different with the reason, or unsupported.

## Why

A document that cannot be searched or copied as it was written is defective for accessibility and for search.

## Oracle first

The reference is the source text, with a stated normalisation. Exact equality for the covered scripts, an explicit list of divergences otherwise.

## Acceptance

A table lists every script and emoji class with its result, a test enforces the table, and a planted wrong ToUnicode entry is caught.

## Comments

### 2026-12-13

The answer key of #66 is in `Docs/oracle.md`, sections 2, 4 and 5. This item no longer waits for #66.

### 2026-12-14: the table

`TextRoundTripTests` holds one row for each script and class, with base and bundled fonts, scalar for scalar. Equal: Latin,
Greek, Cyrillic, Armenian, Georgian, Chinese, Japanese, Korean, Hebrew (it came back with a space after every letter; fixed
in the reader), emoji sequences, ligatures, combining marks, symbols. Intended: the soft hyphen and the zero width space are
not drawn. Refused: Devanagari, Thai. A limit: Arabic and pointed Hebrew come back in the order they lie on the page (new
issue file). A wrong ToUnicode entry planted in a file is caught.

Not covered: vertical text (no row; the engine has no option for it was not checked), system fonts, a viewer's own copy.

Correction to the last line above: the engine has no vertical writing, so vertical text is unsupported.

Later the same day: Arabic and pointed Hebrew now come back in reading order (pointed Hebrew canonically equivalent).
What remains of this issue: a viewer's own copy and system fonts.
