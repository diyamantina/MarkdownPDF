# The XMP packet is not valid XML when a metadata text holds a control character XML 1.0 forbids

Status: CLOSED 2026-12-11: fixed on main and released in 0.20.0; `XMPControlCharacterTests` passed on 2026-12-11. The text below is the record
of the finding. Found 2026-12-07 while adding `sourceURL`, `subject` and `keywords` (landed at main 6ad343c); it was there for the title and the
author before. Read from the code; the reproduction below is the expected result of reading it, not yet run as a test.

## What happens (DOCUMENTED, read in `PDFDocumentMetadata.swift`)

`xmpText` puts each text into the packet after `xmlEscaped`, which replaces only `&`, `<`, `>`, `"` and `'`. XML 1.0 forbids the characters
U+0000 to U+0008, U+000B, U+000C, U+000E to U+001F (and U+FFFE, U+FFFF) even escaped as a character reference, so a title, an author, a
subject, keywords or a source address that holds one makes the XMP packet an ill-formed XML document. The Info dictionary entry is fine.

## Reproduction (to turn into a test)

`PDFOptions(title: "A\u{0001}B")` or `sourceURL: "https://example.com/\u{0001}"`, render any Markdown, read `PDFDocumentReader.xmpMetadata`: the
packet contains the raw U+0001 byte. Any XML parser (and a PDF/A validator) rejects it.

## Not done

- A decision: drop the forbidden characters from the XMP text only (the Info entry keeps the text as given), or refuse the option with an error.
  Recommendation: drop them from the XMP and keep the Info entry, as the Info string is a PDF text string and may hold them.
- The test, with an XML 1.0 well-formedness check of the packet as the oracle, and a case for each forbidden range.
- The default output for texts without these characters must stay byte for byte unchanged (the corpus run).
