# A document cannot carry its source address, a link is not in the structure tree, and there is no repeated footer line

Status: OPEN for part 3 only (a repeated footer line, a feature TileDown does not need). Parts 1 and 2 are on main and released in 0.20.0 (their
tests passed on 2026-12-11); the "not on main" notes below are old. Found 2026-12-07 on a question from the TileDown session (its issue `issues/2026-12-07-the-pdf-links-back-to-its-source-post.md` in
TileDownHQ/tile-down: each article PDF should link back to its source post). Read from the engine source at main 869aeae; nothing was run.

## What is there (DOCUMENTED, read in code)

- A Markdown link or autolink writes a `/Link` annotation with a `/URI` action (`PDFDocumentWriter.addLinkAnnotation`, the renderer's `.link` case).
  So a line "Source: <https://...>" in the body is clickable today.
- The Info dictionary gets `/Title` (`PDFOptions.title`), `/Author` (`PDFOptions.author`, also XMP `dc:creator`) and the engine's `/Producer`.
- Footers: only `PageNumbers` (artifact-marked, may skip page 1) and the `Colophon` after the index.

## Not there (three parts, each "not done")

1. No field for a source address, and no Subject or Keywords: a `sourceURL` (Info custom key and XMP `dc:source`), optional `subject` and `keywords`.
   Status: done in the branch `feat-source-url` (not on main until its hash is granted): `PDFOptions.sourceURL`, `subject`, `keywords`, written
   to Info (`/Source`, `/Subject`, `/Keywords`) and XMP (`dc:source`, `dc:description`, `pdf:Keywords`), read back by `PDFDocumentReader`; the
   corpus of 210 files is byte for byte unchanged. Known and not done: a control character that XML 1.0 forbids (for example U+0001) in any
   of these texts, or in the title and author, is written into the XMP packet as it is, which makes the packet invalid XML. Status: done in the
   branch `fix-xmp-control` (the character is left out of the packet; test with the XML 1.0 `Char` production as oracle). Correction, MEASURED:
   the Info entry is not "fine": it reads back the control character as a question mark (`T?itle`). That alteration is not done (it is the
   Info string encoding's choice; to be looked at on its own).
2. No `Link` structure element: the roles of `PDFTaggedContent.Role` have none, and no object reference ties the annotation to the tree, so a tagged
   PDF has links that a screen reader does not list as links (PDF/UA gap). Status: done for a link on one line, in the branch `link-structure`
   (not on main until its hash is granted): a `Link` element inside the block, its marked content split out of the line's, one object
   reference to one annotation per link and line, the annotation's `/StructParent` and the parent tree entry (ISO 32000-1, 14.7.4.3, 14.7.4.4,
   14.8.4.4.2). NOT done: a link that wraps onto another line is one `Link` element per line, where the standard asks for one element, one
   object reference and a `QuadPoints` annotation over the whole span (issue `2026-12-07-link-wrapped-over-lines-is-one-element-per-line`);
   the PDF/UA-1 clause on links was not read (not obtained), so nothing is claimed about it.
3. No repeated header or footer text (a line with a link on every page, marked as an artifact like the page numbers). Status: not done.

## Done means

Each part with a test that reads the produced PDF with the engine's own reader (the Info and XMP entries; the Link element with its annotation; the
footer on every page and absent from the structure tree's body), the oracle named, the default output byte for byte unchanged when the options are
unset, and the accessibility check of the tagged output.

## Order

The TileDown session's order (2026-12-07): part 1 first (`sourceURL`; Subject and Keywords optional, not needed), part 2 second (it also belongs
to the owner's tagged-PDF order, not only to the back-link), part 3 last (not needed: TileDown puts "Source: <address>" as one body line on page 1,
which works today). TileDown takes no dependency before part 1 is on main and asks for the pin (the hash on main) then.
