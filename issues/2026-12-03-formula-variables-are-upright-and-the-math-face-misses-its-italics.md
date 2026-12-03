---
title: "Variables of a formula are upright: the math face's italic letters are not found, and plain formulas never use it"
state: closed
labels: ["bug"]
created: 2026-12-03
updated: 2026-12-03
---

## What happens

At head `1fdf87a` a typeset formula draws its variables upright and a typed minus as a hyphen. Three causes, reproduced:

1. MathTypeset chose the typed character as the glyph (its issue 14).
2. The math face was read through its format 4 character map, which ends at U+FFFF, so every math italic letter but `h` counted as missing (`MathItalicGlyphTests.covered`).
3. A formula of plain letters never switched the math face on, so `$a + b$` was set in the text face (`MathItalicGlyphTests.plainLetters`).

## Fixed

In the commit that adds this file. It needs the MathTypeset release of the same day. See `Knowledge/math-italic.md`.

## Left open

The italic correction of the MATH table is not applied: an accent over a slanted letter sits a little to the left. With text faces of the caller's own, a formula that needs no symbol stays in them.
