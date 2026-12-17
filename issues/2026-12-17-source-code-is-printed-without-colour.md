---
title: "Source code is printed without colour"
state: open
labels: [enhancement]
created: 2026-12-17
updated: 2026-12-17
---

## The order, word for word (17 December 2026)

"I want sourcecode printed with syntahx hilite"

## What happens

Fenced code is drawn in one colour unless `codeSyntaxHighlighting` is `.enabled`. The default is `.disabled`, and so are `--syntax-highlighting` of `mdpdf` and
the PDF export of TileDown, which never sets it. CSS, Markdown, Objective-C, JSX, differences and shell sessions are not coloured even then.

## Acceptance

1. A block with a named language is coloured by default, and it can be switched off.
2. The languages are listed. Swift, shell, JSON, YAML, XML, HTML, CSS, SQL, Markdown and C are among them.
3. Every colour reads on its background with a contrast of at least 4.5 to 1, checked by a test for each theme. Keywords and comments can be told apart
   without colour.
4. A language that is not known, and code without a language, stay plain. Nothing is guessed.
5. The text copied, searched or read aloud is exactly the code.
6. Page breaks and page counts stay as they were.
7. The time for a large document is measured before and after.

## Done in this package (17 December 2026)

- 1 to 6: `CodeLexerTests`, `CodeColourTests`, `CodeApprovedLookTests`. The look was shown on a page and found good.
- 5 and 6, measured: of 12515 documents 4447 have code in colour now. In all of them every letter stands where it stood, and no document has another number
  of pages.
- 7: one block of 20000 lines of Swift, release build, median of nine runs, twice: 19.1 and 17.4 seconds without colour, 20.2 and 19.2 with it, so 6 to 10 of
  100 more. The file grows by a third, from 18.2 to 24.2 MB, since it names a colour for each word.

## Still open

- `set(value) { }` and `willSet(value) { }` in Swift have the colour of a call. `get { }`, `set { }` and `didSet { }` are right.
- `mdpdf` and the PDF export of TileDown do not colour by default yet.
- The lexer as a product of its own, so that a web page and a PDF colour the same words.
