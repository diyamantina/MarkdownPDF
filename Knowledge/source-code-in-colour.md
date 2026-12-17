# Source code in colour

How the lexer in `Sources/MarkdownPDFCode` is made, and what drawing its pieces taught.

## Rules it keeps

- The pieces of a source are the source, byte for byte, for broken code as well. MEASURED: `CodeLexerTests.broken` (400 made up sources in each language), and a run over
  28355 real files, 181 MB, without a gap (17 December 2026).
- The time grows with the length. A search that may run to the end and fail is made once and remembered (`missing`, `unpaired`). MEASURED: `CodeLexerTests.time`.
- A language is taken from the fence and never guessed. The lexer is no parser: it looks one word ahead at most.

## A product of its own

`MarkdownPDFCode` holds the lexer and needs nothing but the namespace target, so a program that makes web pages can colour the same words without the engine.
`MarkdownPDF.Code.pieces(of:language:)` is its one function. The colours stay with whoever draws: `CodeSyntaxTheme` here, a style sheet on a page.

## What it does not know

- A regular expression literal (`/a"b/`) is read as operators and a quote. UNVERIFIED how often that shows.
- Code inside a text stands out in Swift (`\( )`), JavaScript and Kotlin (`${ }`), and shell. Raw strings of Swift (`\#( )`), and the braces of Python, C# and Ruby do not.
- Swift: 713390 keywords were coloured in the real files. 26249 words that could be keywords were left plain: 18844 labels before a colon, 4422 members behind a dot, and
  2983 others, which are first words of a double label, `in line: String`. MEASURED. Eight of those were wrong, `is B` in `case is A, is B:`, and were mended.
- Swift: `set(a) { }` as a call with a closure behind it is coloured as the accessor `set(value) { }`, and `willSet` the same. The words alone do not tell them apart.

## Drawing

- The lines are broken as plain text first and coloured after. So colour cannot move a letter, a line or a page. MEASURED: `CodeColourTests.places`.
- The heavier keyword is the same letter with an outline of 3 percent of the size (`2 Tr`), the slanted comment the same letter under a slanted matrix (`Tm`). Both keep the
  width, work for every face, and put no second font into the file.
- A `_` that is a run of its own breaks the copied line in the text reader of macOS: `func f(_` and `a: Int)` come out as two lines. The glyph is so low that it is taken for
  another line. MEASURED on macOS 27.3 with a page of such lines, read before and after. So a lone `_` always goes with the sign beside it (`CodeColourTests.lowLine`).
- The look was judged by eye and is pinned by `CodeApprovedLookTests`: values, the two styles, and the kinds on one page.
