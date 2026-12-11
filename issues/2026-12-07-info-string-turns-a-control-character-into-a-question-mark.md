# A control character in a document text is written to the Info dictionary as a question mark

Status: CLOSED 2026-12-11: on main and released in 0.20.0; `InfoTextStringTests` passed on 2026-12-11. Found 2026-12-07 while fixing the XMP packet (engine
main 6f78737); decided on the reading of ISO 32000-1 below.

## What happened (MEASURED)

- `PDFOptions(title: "T\u{1}itle")` rendered and read back with `PDFDocumentReader`: `title` was `"T?itle"`.
- Cause, read in `PDFSyntax.Value.pdfTextString(_:as:)` (`.unicode` is the default): a text with no character outside ASCII is written as a
  plain literal string, one byte for each character, so U+0001 was one byte 0x01; a text with a character outside ASCII is written as
  UTF-16BE behind a byte order mark. Before the fix 43 of the new test cases failed, every code below U+0020 except tab, line feed and
  carriage return, U+007F, U+FFFE and U+FFFF (the reader returned a question mark for the undefined ones, and for 0x18 to 0x1F a different
  character, see below).

## What the standard says (DOCUMENTED, ISO 32000-1:2008, 7.9.2.2 and Annex D.3, Table D.2; read from the text)

- A text string is PDFDocEncoding or UTF-16BE with the byte order mark U+FEFF.
- Table D.2: the codes 0x00 to 0x08, 0x0B, 0x0C, 0x0E to 0x17, 0x7F (and 0x9F, 0xAD) are undefined in PDFDocEncoding; 0x09, 0x0A and 0x0D are
  defined; **0x18 to 0x1F are not controls but the characters breve, caron, circumflex accent, dot above, double acute accent, ogonek, ring
  above and small tilde** (U+02D8 and so on). So a control U+0018 to U+001F written as one byte is read by any conforming reader as an
  accent: a changed text, not a lost one.
- In a UTF-16BE text string U+001B opens a language escape (U+001B, a language code, an optional country code, U+001B).

## The decision (the orchestrator's recommendation, tested against the reading above and kept)

A character that XML 1.0 does not allow is left out of every text string, so the Info dictionary and the XMP packet agree (the packet already
did): U+0000 to U+0008, U+000B, U+000C, U+000E to U+001F, U+FFFE, U+FFFF. Where the text is written as PDFDocEncoding (ASCII only) U+007F is left
out too, because the table leaves it undefined; in a UTF-16BE string it is kept (it is an ordinary character there, and XML allows it). Tab,
line feed and carriage return stay. Done in `pdfTextString`, so it also holds for the outline titles and the alternative texts of the tagged
structure, which are text strings as well.

Why not keep the character as UTF-16BE: it would make the same title differ between its ASCII-only form (undefined or another character) and
its accented form, the packet could not carry it, and U+001B is a language escape. A visible loss that is the same everywhere is the lesser
harm; the character is not text a person reads.

## Test

`Tests/MarkdownPDFTests/InfoTextStringTests.swift`: all 128 codes below 0x80 in an ASCII-only title (answer key: Table D.2, the codes written
as themselves are tab, line feed, carriage return and 0x20 to 0x7E), 13 codes in a title with an accented letter (answer key: the XML `Char`
production), the same rule for author, subject, keywords and source address, and the agreement of the Info title with the XMP packet; a planted
fault on the key itself.

## Not done

- Annex D was read for the table of codes below 0x80 and the rows 0x7F, 0x9F and 0xAD; the codes 0x80 to 0xFF were not checked against the
  writer (an ASCII-only text never writes them; a text with other characters goes to UTF-16BE).
- The reader's `textString` was not changed.
