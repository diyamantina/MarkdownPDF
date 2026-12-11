---
title: "Numbers read from a PDF, a font or an image are converted with Int and trap on wasm32 (and on any machine for the huge ones)"
state: closed
labels: ["bug"]
created: 2026-12-06
updated: 2026-12-11
---

## What happens

`Int` is 32 bits on wasm32. `Int(x)` of a `Double` whose magnitude is above 2147483647, and `Int(u)` of a `UInt32` of 2147483648 or more, trap there. On 64-bit machines a `Double` of 9.2e18 or more, a NaN or an infinity traps the same way. Where the number comes from a file the engine reads (a PDF it inspects, a font, an image), a malformed or hostile file ends the process.

## Where (a search of Sources/MarkdownPDF on 2026-12-06; nothing here was run)

Double from a PDF being read, not handled:

- `PDFReadScanner.swift:297`: `Int(value)` of the `/Length` of a stream.
- `PDFReadStructure.swift:123` (`/Size` of the trailer) and `:167` (an indirect `/Length`).
- `PDFReadObjects.swift:46` (`Int(count)`) and `:58` (`Int(position)`), the cross-reference section.
- `PDFReadContent.swift:81` (`Int(first)`, `/FirstChar`) and `:119`.

UInt32 from a font or an image to `Int`, not handled (traps on wasm32 for a value of 2^31 or more):

- `TrueTypeGlyphMapper.swift:292`, `TrueTypeFontParser.swift:722`, `:284` and `:450` (`Int(length)`), `TrueTypeFontSubsetter.swift:546`, `PNGDecoder.swift:122`, `:176`, `:177`.

Double from the document itself, bounded by the page and the fonts, not reachable by a value of 2^31 in normal input (not changed):

- `PDFDocumentWriter.swift:603`, `:614`, `:656` (font units scaled to a thousand), `MarkdownPDFRenderer.swift:2721`, `:3539`, `:4503`, `:4594`, `:6423` (counts of columns, rows and lines from the page size), `PDFPageCanvas.swift:719` (at most four quarters of a circle), `TileBlock.swift:54` and `:59` (at most 10000 and 100).

Handled: `formatChartNumber` (`MarkdownPDFRenderer.swift`, `Int64`; see `Knowledge/wasm32-build.md`).

## Done, 2026-12-11

The conversions of file values listed above are checked: the reader throws `ReadError.malformed`, a font throws
`TrueTypeFontError.malformedTable`, an image fails to decode. Found with them and fixed: a negative cross-reference
count, a stream length near `Int.max` overflowing a sum, a huge object number before `R`, and a width table or character
map range naming millions of codes. `PDFReaderHostileNumberTests` plants each in a small file; with the old conversion
put back the test process dies with "Double value cannot be converted to Int".

Not done: no run on wasm32 (the font side is proved with `Int32` standing for `Int`, the image side by reading only). The
search is by pattern and can miss a conversion. A file with very many ranges of 65536 codes each can still take much
memory.
