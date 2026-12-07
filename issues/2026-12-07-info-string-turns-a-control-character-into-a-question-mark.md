# A control character in a document text is written to the Info dictionary as a question mark

Status: OPEN. Found 2026-12-07 while fixing the XMP packet (engine main 6f78737). The decision on what the Info string should hold is the
owner's to make through the orchestrator; nothing is changed yet.

## What happens (MEASURED)

- `PDFOptions(title: "T\u{1}itle")` rendered and read back with `PDFDocumentReader`: `title` is `"T?itle"`.
- Cause read in `PDFSyntax.Value.pdfTextString(_:as:)` (`.unicode` is the default): a text with no character outside ASCII is written as a
  plain literal string (`.pdfString`), which does not carry a control character, and the reader sees a question mark. A text with any
  character outside ASCII is written as UTF-16BE with a byte order mark, which can carry U+0001. So the same control character is lost in
  an ASCII-only title and could be kept in an accented one (not measured).

## What the standard says (DOCUMENTED, ISO 32000-1:2008, 7.9.2.2 and 7.9.2.3; read from the text, file page 94 to 95)

- A text string is PDFDocEncoding or UTF-16BE with the byte order mark U+FEFF. UTF-16BE "can encode all Unicode characters"; PDFDocEncoding
  "does not support all Unicode characters".
- In a Unicode text string the value U+001B starts a language escape (U+001B, a 2 byte language code, an optional 2 byte country code,
  U+001B). So U+001B in a title is not plain text in a Unicode string and needs its own decision.
- Annex D (PDFDocEncoding table) was not read: whether a control code below U+0020 has a PDFDocEncoding character is UNVERIFIED.

## Not done

- The reader's side: whether `textString` should return the character.
- The writer's choice for a control character: keep it (as UTF-16BE) or drop it (as the XMP packet now does), and U+001B on its own.
- A test with the reader as the oracle for both choices.
