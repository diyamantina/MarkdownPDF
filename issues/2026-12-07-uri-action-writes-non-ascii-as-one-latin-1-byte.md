# A link's URI action holds a non-ASCII letter as one Latin-1 byte, not as percent-encoded UTF-8

Status: CLOSED 2026-12-11: fixed on main and released in 0.20.0; `LinkURIEncodingTests` passed on 2026-12-11. The text below is the record of
the finding. Reported 2026-12-07 by the TileDown session, MEASURED by them on a built file (the engine of that day).

## What happens

The autolink `<https://example.com/docs/blog/café%20(x)/>` is written as `/Subtype /Link` with the action
`/URI (https://example.com/docs/blog/caf\351%20\(x\)/)`: the `é` is the single byte octal 351 (Latin-1). The PDF specification asks for 7-bit ASCII
in a URI action, so a non-ASCII character belongs there as UTF-8 percent-encoding (`%C3%A9`), while the text shown on the page stays as written.
How Preview and other viewers treat the Latin-1 byte is UNVERIFIED. The cause is read from `PDFDocumentWriter.uriAction` (`.pdfString(uri)`, which
encodes the string as 8-bit text); the heading that is itself a link adds its own annotation, so the same string is written twice.

## Reproduction

`MarkdownPDFRenderer().render(markdown: "<https://example.com/docs/blog/caf\u{00E9}%20(x)/>")`, then search the bytes for `/URI (`: the action
holds `caf\351`. The test should read the annotation with the engine's reader (`PDFDocumentReader` links) and require 7-bit ASCII bytes only.

## Not done

- The encoding of the action: percent-encode every non-ASCII character as UTF-8 and leave existing `%XX` sequences, the reserved characters and
  the ASCII text as they are (a URI that is already percent-encoded must not be encoded twice).
- The test, with cases for a Latin-1 letter, a letter beyond U+00FF, an emoji, an already encoded address and a very long address.
- The default output for an ASCII address must stay byte for byte unchanged (the corpus run).
