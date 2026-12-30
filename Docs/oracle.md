# The answer key, surface by surface

This document says, for every correctness surface of the library, what decides whether output is right (issue 66).
A passing test that only compares the code with itself does not count as an answer, and where nothing else exists
the section says so under **Open**.

`OracleDocumentTests` fails when a surface has no section, when a section lacks one of its fields or leaves it
empty, or when a suite named here is not in the test target.

## How to read a section

- **Question**: what has to be right.
- **Domain**: which inputs are covered.
- **Authority**: what makes the expected answer correct, with the suites that hold it.
- **Equivalence**: what counts as equal. Exact unless a tolerance is named.
- **Failure report**: what a failing case shows.
- **Cases**: every input is handled, failed, unsupported, intentionally divergent, ineligible or blocked.
- **Negative controls**: the planted or malformed case that must be seen.
- **Parity**: an optimized path compared with the plain one.
- **Open**: what no authority decides yet. "Nothing named" means no gap was found while this was written, not that
  none exists.

## Rules for all surfaces

- A case that cannot run is reported as skipped with its reason (a Swift Testing trait), never passed by an early
  return. Where this is not yet true, the surface says so under Open.
- Suites run by the pre-push hook are all but those in `scripts/heavy-suites.txt`; `scripts/check-heavy.sh` runs
  every suite.
- Two instruments are opt in and reported as skipped otherwise: `CorpusTests` (renders the corpus to a folder so
  two builds can be compared byte for byte, set `CORPUS_OUT`) and `WholeSetCoverageTests` (set
  `MARKDOWNPDF_WHOLE_SET=check`). The corpus is a differential between builds: it shows that something changed,
  never that it was right.
- The package's own reader and the writer have one author. A mistake they share is not caught by comparing them.
  Byte inspection that shares no code with the reader (`PDFInspector`, `ContentStreamGeometry`) and files typed by
  hand (`HandWrittenPDF`) narrow that gap and do not close it.
- What needs pixels or a conformance validator is not verified; the list is [NOT-VERIFIED.md](NOT-VERIFIED.md).

## 1. PDF writer

- **Question**: are objects, the cross-reference table, streams, the page tree, outlines, links, named destinations
  and metadata well formed and as the document asked?
- **Domain**: every file the engine writes, under every option.
- **Authority**: the file format as ISO 32000 defines it, applied to the bytes: `PDFStructuralValidationTests`
  (byte inspection), `PDFSyntaxTests`, `PDFDocumentStructureTests`, `PDFObjectRegistryTests`,
  `PDFHeadingDestinationNameTests`, `OutlineDepthTests`, `OutlineOptionsMatrixTests`, `LinkStructureTests`,
  `LinkURIEncodingTests`, `LinkDestinationFormsTests`, `SourceMetadataTests`, `XMPControlCharacterTests`, and the
  structure check held by `PDFDocumentReaderStructureTests`. `PDFWrittenFileCorpusTests` writes every Markdown document
  of the fixtures four ways and checks each file with that check, the byte inspector, and the widths of each embedded
  font against the `hmtx` table or the CFF charstrings of the program in the same file, and each font subset against
  the glyphs the pages show with it (`PDFSubsetGlyphCheck`). `scripts/check-written-files.sh`, part of
  `scripts/check-heavy.sh`, does the same for every file the other tests render (`PDFKeptFileTests`).
- **Equivalence**: exact serialized text for object forms; exact offsets and lengths; every reference resolves and every
  object is reached from the trailer; each `/W` width is the font's own, rounded to the thousandth of an em.
- **Failure report**: the structure check names the object and the fault; a serialization test shows expected and
  actual text.
- **Cases**: handled: what the engine writes. Unsupported: encryption and incremental updates are not written.
  Blocked: how a viewer treats a link with `/QuadPoints` was not tried.
- **Negative controls**: broken offsets, a wrong stream length, missing page keys, a missing reference and an
  unknown named destination are each rejected; a truncated file and a file moved by one byte are reported.
- **Parity**: compressed and plain streams of one document are held by `PDFDeflateTests`.
- **Open**: validity against ISO 32000 as a whole has no checker outside this package. The corpus walk is over the
  fixture documents, not over every file another test writes, and its fonts are the bundled TrueType ones: the widths of
  a CFF font are not compared.

## 2. PDF reader

- **Question**: do pages, size, text, words, metadata and structure read back as the file holds them, and is
  everything else refused?
- **Domain**: the files the engine writes. A foreign or malformed file must give a typed error.
- **Authority**: files typed by hand, whose content is known before the reader sees them:
  `PDFDocumentReaderTests`, `PDFDocumentReaderStructureTests`, `PDFReadBackValidationTests`,
  `PDFReadNestingTests`, `PDFReadTreeDepthTests`, `PDFReaderHostileNumberTests`, and the corpus of damaged and hostile
  files with the exact error of each, `PDFReaderHostileCorpusTests`. The source text is the answer for text drawn and
  read back, script by script: `TextRoundTripTests`.
- **Equivalence**: exact strings and numbers. A word box is one em tall, the line box of the renderer.
- **Failure report**: the thrown error, or the expected and actual value of the hand-written file.
- **Cases**: handled: the engine's feature set. Unsupported: anything outside it, refused. Intentionally divergent:
  text outside the page is reported, not dropped. Blocked: general validity for viewers.
- **Negative controls**: the hand-written faults, the hostile numbers and the depth limits.
- **Parity**: none, there is one reading path.
- **Bounds**, for a file of n bytes: one stream decodes to at most 256 MiB; all the streams of one read to at most
  16 MiB + 2048 n and never more than 1 GiB (a stream counted each time it is decoded); the objects references ask for
  to at most 16 MiB + 64 n bytes (an object counted each time); the width tables and character maps name at most
  262144 + 64 n codes and never more than 4194304, a font that pages share read once. Marked content nests at most 256
  deep, and nesting and tree depth have their own limits.
- **Open**: time is bounded only through these counts of work: none is measured (issue 68).

## 3. TrueType and CFF fonts

- **Question**: are fonts parsed, subset and embedded with the right glyphs, widths and text mapping?
- **Domain**: TrueType and CFF programs, single faces and collections, the embedding policy bits, the standard base
  fonts.
- **Authority**: fonts built by hand in the tests; charsets recorded from an independent tool for the CFF fixture;
  the published Adobe metrics for base fonts. `TrueTypeFontParserTests`, `TrueTypeFontSubsetterTests`,
  `TrueTypeGlyphMapperTests`, `TrueTypeGlyphOutlineTests`, `CFFFontTests`, `CFFRenderIntegrationTests`,
  `SingleFaceSFNTAssemblerTests`, `StandardFontWidthTests`, `PDFToUnicodeCMapTests`. For the subset of a name-keyed CFF the
  authority is the whole face, read by the outline interpreter of MathTypeset: `CFFNameKeyedSubsetTests`, every glyph.
- **Equivalence**: exact glyph ids, widths, outlines, checksums and mappings; two subset builds give the same bytes.
- **Failure report**: the typed error, or expected and actual ids and widths.
- **Cases**: handled: the formats above. Unsupported: restricted and bitmap only embedding, unknown cmap formats
  and containers, each with a typed error. Ineligible: cases that need a macOS system font. Blocked: whether the
  embedded CFF outlines draw (no rasterizer).
- **Negative controls**: malformed tables are refused with a typed error; bounded truncation and corruption of CFF
  throws and never crashes.
- **Parity**: none, no pair of paths is compared.
- **Open**: on a machine without the macOS fonts those cases are skipped, so a CID-keyed CFF is checked on macOS only. The
  name-keyed one is checked with the bundled math face.

## 4. Text shaping

- **Question**: are the right glyphs chosen, placed and ordered, and does the text read back in logical order?
- **Domain**: Latin ligatures and combining marks, Arabic joining and marks, pointed Hebrew, one paragraph of mixed
  direction, vertical CJK.
- **Authority**: `hb-shape` as an outside witness (`ArabicShaperTests`, `ArabicMarkPositioningTests`,
  `ArabicRenderIntegrationTests`, `HebrewShaperTests`); values recorded from fontTools and from CoreText
  (`GSUBContextualParsingTests`, `VerticalTextShaperTests`); Unicode data (`CanonicalCombiningClassTests`); cases
  worked by hand and, for the order of mixed lines, both conformance files of Unicode 17 (`BidiParagraphOrderingTests`, `BidiConformanceTests`, `ArabicContextualMatchTests`, `GPOSTableTests`,
  `GPOSValueRecordStrideTests`, `GDEFTableTests`, `OpenTypeClassDefTests`, `OpenTypeShaperTests`,
  `ShapedTextMappingTests`, `VerticalTextBlockTests`).
- **Equivalence**: exact glyph ids, offsets in font units, and source text.
- **Failure report**: the word as code points with both glyph runs.
- **Cases**: handled: the domain above. Unsupported: other scripts, with a typed error,
  and format 2 contextual lookups, which are passed over. Intentionally divergent: Thai and Khmer stay unbroken.
  Ineligible: `hb-shape` not installed, reported as skipped.
- **Negative controls**: rules that must not match, leading marks, malformed GSUB and class tables.
- **Parity**: none.
- **Open**: a control of direction that is opened in one line of a paragraph and closed in another (issue file
  `2026-12-17-a-control-of-direction-ends-with-its-line`). Cases that need a macOS font are checked on macOS only.

## 5. Colour emoji and symbols

- **Question**: is every character drawn from a face that has it, or reported, and never replaced by a wrong one?
- **Domain**: every entry of the committed `emoji-test.txt` and the named symbol blocks; the COLR and CPAL tables.
- **Authority**: the Unicode data files and the faces' own character maps: `SymbolOracleTests`,
  `WholeSetCoverageTests`, `ColorTableTests`, `ColorEmojiTests`, `EmojiSegmenterTests`,
  `EmojiSequenceBehaviourTests`, `EmojiAlphaTests`, `BundledEmojiFaceTests`, `CallerEmojiFaceTests`,
  `GlyphFallbackTests`.
- **Equivalence**: exact lists of what is drawn and what is reported; exact text read back.
- **Failure report**: the entries that are wrong, by code points and reason.
- **Cases**: handled: drawn. Unsupported: reported by name. Ineligible: a fixture face absent, reported as skipped.
  Blocked: the composited colour on the page (no rasterizer).
- **Negative controls**: every malformed COLR and CPAL is refused; a stripped deployment reports every symbol.
- **Parity**: a run without emoji gives the same bytes with and without the colour face.
- **Open**: nothing named beyond the pixels.

## 6. Markdown parser and block layout

- **Question**: is the source read into the right blocks and inlines, and are they placed without loss, overlap or a
  break where none may be?
- **Domain**: the parser is the `ExtendedMarkdown` package (CommonMark with the GFM, math and index extensions);
  layout is every block the renderer draws.
- **Authority**: for the parser, the CommonMark text, cited by section in that package's tests (HTML blocks, link
  destinations, code spans), and worked cases; its suites are in that repository. For layout, closed forms and the
  word boxes read from the file: `PDFVisualLayoutValidationTests`, `TableColumnFloorsTests`, `TableWordBreakTests`,
  `TableHeaderAndLinkTests`, `KeepTogetherTests`, `HeadingWithPictureTests`, `LineBreakOpportunityDetectorTests`,
  `LineWrapTrailingSpaceTests`, `LineHeightScaleTests`, `ClosingPunctuationTests`,
  `ClosingPunctuationAfterCodeTests`, `ClosingPunctuationHangTests`, `CodeBlockSpacingTests`,
  `NestingDepthTests`, `NestingDepthLargeTests`, `MarkdownPDFRendererTests`, `FixtureTests`,
  `HTMLCommentRenderTests`, `CoreAliasTests`, `BoxDrawingTransliterationTests`.
- **Equivalence**: exact blocks from the parser; which page a word is on; boxes that do not overlap or leave the
  page; the exact level of a column floor.
- **Failure report**: the source, the page, and the words or boxes that collide.
- **Cases**: handled: the parsed subset. Intentionally divergent: nesting past 32 levels becomes prose; link forms
  CommonMark refuses that are still read as before. Unsupported: what the parser does not know stays visible text.
  Blocked: the look of a page.
- **Negative controls**: overlapping words, collisions hidden behind columns, over-printed text and a glyph without
  width are each rejected by the layout check.
- **Parity**: none.
- **Checked in the reader's own repository**: all 652 examples of the CommonMark specification run there as a set. 615 are met, each of the other
  37 is named with its reason (ExtendedMarkdown, `Knowledge/specification-examples.md`).
- **Open**: nothing named.

## 7. Drawn content: charts, Mermaid, tiles, code highlighting

- **Question**: does each drawing show the data and the graph that were written, inside the page?
- **Domain**: native charts, the supported Mermaid subset, tile blocks, highlighted source code.
- **Authority**: closed forms and answer keys that share no code with the renderer: `ChartTickLabelTests`,
  `ChartDoughnutTests`, `ChartNumberFormatTests`, `ChartAxisTitleTests`, `ChartLegendWidthTests`,
  `ChartLegendSwatchTests`, `ChartLegendTruncationTests`, `ChartLongTitleTests`, `ChartHugeValueTests`,
  `ChartFixtureLabelTests`; `MermaidDiagramTests`, `MermaidEdgeRouteTests`, `MermaidEdgeAttachmentTests`,
  `MermaidEdgeEndTests`, `MermaidNodeShapeTests`, `MermaidLayoutGoldenTests`; `TileBlockTests`,
  `TileFlowTests` (one answer file shared with the web renderer), `TileApprovedGeometryTests`,
  `TileBlockRenderTests`, `TilePanelTests`, `TileTimelineTests`, `TileTaggingTests`, `TileFormulaTests`,
  `TilePageLinesTests`; `CodeLexerTests` (kinds worked by hand, broken code in every
  language), `CodeColourTests` (the coloured page against the plain one), `CodeApprovedLookTests` (the look judged by eye).
- **Equivalence**: exact geometry from the closed form, a named tolerance where a test compares read-back
  coordinates, exact token lists; the golden layout is exact to a hundredth of a point.
- **Failure report**: the chart or diagram by name with the run or box that left its place.
- **Cases**: handled: the subsets. Unsupported: refused by name, shown as source or as a block that says why.
  Ineligible: nothing named. Blocked: the look of a drawing.
- **Negative controls**: dense or invalid input is refused. No fault is planted to show that the geometry keys can
  fail.
- **Parity**: the PDF flow tile against the web layout through the shared answer file.
- **Open**: bar heights and the positions of line and scatter points have no answer key (issue file
  `2026-12-13-chart-bars-and-points-have-no-answer-key`). The golden layout shows change, not correctness.

## 8. Tagged PDF

- **Question**: does the structure tree carry the content in reading order, and does a PDF/UA or PDF/A request give
  a file of that profile?
- **Domain**: tagged output, PDF/UA-1 and PDF/A-2a.
- **Authority**: ISO 14289-1 and ISO 19005-2 for the profiles, of which only the named prerequisites are checked:
  `PDFTaggedContentTests`, `PDFFormulaAlternativeTests`, `PDFInlineFormulaAlternativeTests`,
  `PDFDecorativeImageTests`, `LinkStructureTests`, `TileTaggingTests`, `BundledFontsTests`.
- **Equivalence**: exact structure elements and reading order; each required fact present.
- **Failure report**: the missing fact by name, or the element expected and found.
- **Cases**: handled: the structure and the prerequisites. Unsupported: a profile with base fonts or without a
  title, refused. Blocked: conformance itself (no validator).
- **Negative controls**: a plain render is rejected with each missing fact named.
- **Parity**: none.
- **Open**: no validator, so no file is known to conform (issue 74).

## 9. Index and table of contents

- **Question**: does every entry name the pages that really hold the term or heading, and link to them?
- **Domain**: index markers and term lists with variants; headings; custom page numbering.
- **Authority**: closed forms and a generated document with a known word to page map: `IndexCollationTests`,
  `IndexTermMatcherTests`, `IndexRenderTests`, `IndexVariantTests`, `OutlineOptionsMatrixTests`, `ColophonTests`.
- **Equivalence**: exact page lists, order and ranges.
- **Failure report**: the term with expected and listed pages.
- **Cases**: handled: the above. Unsupported: an empty form, a typed error. Intentionally divergent: code, math,
  link destinations and the colophon are not searched.
- **Negative controls**: a term found only where the index does not search makes no entry.
- **Parity**: two readers of page text must list the same pages.
- **Open**: nothing named.

## 10. Math adapter

- **Question**: does a formula reach MathTypeset as written and come back drawn, readable and tagged?
- **Domain**: the supported TeX subset, inline and display, also inside tiles.
- **Authority**: MathTypeset's own answer key (its `docs/oracle.md`) for typesetting; here the hand-off:
  `MarkdownMathParserTests`, `MarkdownMathLayoutTests`, `DisplayMathSpacingTests`, `MathItalicGlyphTests`,
  `MathSymbolFontTests`, `PDFFormulaAlternativeTests`.
- **Equivalence**: exact parse and linearized text; geometry relations of the layout; exact text read back.
- **Failure report**: the formula with expected and actual parse or text.
- **Cases**: handled: the subset. Unsupported: shown as its source. Blocked: the look of a formula.
- **Negative controls**: malformed delimiters are rejected and fall back to visible source.
- **Parity**: none, font metrics and default metrics give different layouts by design.
- **Open**: a change of MathTypeset is seen only as far as these cases reach, because the manifest follows its main
  branch (issue 82).

## 11. Images

- **Question**: does a decoded or embedded image hold exactly the samples of the file?
- **Domain**: PNG of every colour type, depth, interlace and compression; JPEG passed through.
- **Authority**: an encoder written for the tests from a known sample grid, and the check value of the PNG
  specification: `PNGDecoderTests`, `PNGImageRenderTests`.
- **Equivalence**: every channel of every pixel, exactly.
- **Failure report**: the image variant and the first differing sample.
- **Cases**: handled: the domain. Unsupported: unreadable files become a placeholder. Blocked: compositing on the
  page (no rasterizer).
- **Negative controls**: malformed files and a forged huge header are rejected.
- **Parity**: the pass-through of an 8 bit RGB PNG keeps the bytes of the file.
- **Open**: nothing named beyond the pixels.

## 12. Deflate coder

- **Question**: does what is compressed inflate to the same bytes?
- **Domain**: zlib streams with stored, fixed and dynamic blocks on reading; the engine's own blocks on writing.
- **Authority**: RFC 1950 and RFC 1951, through a round trip and an encoder written for the tests:
  `PDFDeflateTests`.
- **Equivalence**: byte equal.
- **Failure report**: the block kind and the differing output or error.
- **Cases**: handled: the domain. Unsupported: compression that saves nothing is not applied.
- **Negative controls**: truncated, corrupted and over-subscribed streams are rejected.
- **Parity**: compression is optional, and the round trip holds it to the plain bytes.
- **Open**: no outside inflater reads the engine's streams.

## 13. Cover

- **Question**: is the image fitted to the first page as stated, and do numbering and links start after it?
- **Domain**: cover images of any aspect, with and without page numbers, contents and index.
- **Authority**: the closed form of the fit: `PDFCoverFitTests`, `CoverPageTests`.
- **Equivalence**: exact rectangles; the fit snaps within 0.1 percent of the aspect ratio.
- **Failure report**: expected and drawn rectangle, or the page a number or link points at.
- **Cases**: handled: the domain. Unsupported: a missing or undecodable file, a typed error. Blocked: pixels.
- **Negative controls**: a missing file and undecodable data throw.
- **Parity**: a document without the option is unchanged.
- **Open**: nothing named beyond the pixels.

## 14. Colophon

- **Question**: is the colophon the last page, with the stated text, links and entries?
- **Domain**: default and custom text, with every other option.
- **Authority**: the specified Markdown and the page order rules: `ColophonTests`.
- **Equivalence**: exact blocks, page order and entries.
- **Failure report**: the page or entry expected and found.
- **Cases**: handled: the domain. Unsupported: empty custom text, an error.
- **Negative controls**: empty custom text fails the render.
- **Parity**: a disabled colophon leaves the bytes unchanged.
- **Open**: nothing named.

## 15. Page numbers and page labels

- **Question**: does each footer, contents entry and index reference print the right number in the right place?
- **Domain**: the formats, a first number, skipped pages, alternate positions, roman numerals to 3999.
- **Authority**: closed forms: `PageNumberTests`, `IndexCollationTests`, `CoverPageTests`.
- **Equivalence**: exact strings and positions.
- **Failure report**: the page with expected and printed label.
- **Cases**: handled: the domain. Unsupported: a margin too small for the footer, an error. Intentionally
  divergent: outside 1 to 3999 a roman request prints decimal.
- **Negative controls**: the margin error.
- **Parity**: contents and footers agree.
- **Open**: nothing named.

## 16. Undrawn-character report and its policy

- **Question**: does the report name exactly what was not drawn, and does a strict render fail on it?
- **Domain**: any text, with the bundled faces present or absent.
- **Authority**: the faces' character maps and the bytes of the page: `UndrawnCharacterReportTests`,
  `SymbolOracleTests`, `UndrawableEmojiTests`. For the notes: the source itself, every note of it is drawn or named, `LostNoteReportTests`.
  For the pictures: the pages themselves, each picture is a figure of the tagged PDF or named, in 18 places and with 5 kinds of file, `LostPictureReportTests`.
- **Equivalence**: exact list, reasons and counts; the same report on a second run.
- **Failure report**: the characters missing from or extra in the list.
- **Cases**: handled: reported or drawn. Ineligible: nothing named.
- **Negative controls**: a stripped deployment must report and must throw when strict.
- **Parity**: the render without a report is unchanged byte for byte.
- **Open**: nothing named.

## 17. Merge render

- **Question**: do several sources become one document without sharing what belongs to one of them?
- **Domain**: any number of sources, with relative images, repeated headings and footnote labels.
- **Authority**: the stated rules and the single document path: `MergeRenderTests`, `ColophonTests`,
  `HTMLCommentRenderTests`.
- **Equivalence**: byte equal for one source; exact destinations and pages otherwise.
- **Failure report**: the destination, footnote or page that clashed.
- **Cases**: handled: the domain. Intentionally divergent: none.
- **Negative controls**: a footnote reference must not borrow another source's definition.
- **Parity**: one source against the single document call.
- **Open**: nothing named.

## 18. Resume template

- **Question**: does structured resume data become the stated Markdown, with every field kept and escaped?
- **Domain**: the resume model, including omitted arrays and fields marked as Markdown.
- **Authority**: the template's stated rules, worked by hand: `ResumeMarkdownTemplateTests`, in the resume test
  target; the drawn result falls under the sections above.
- **Equivalence**: exact strings.
- **Failure report**: expected and produced Markdown.
- **Cases**: handled: the model. Unsupported: a field cannot start a block or span lines.
- **Negative controls**: fields holding Markdown characters must not be read as Markdown.
- **Parity**: none.
- **Open**: nothing named.

## The 1.0 items and what they stand on

Every item below states its own reference in its issue. None waits for this document any longer; the ones with a
missing instrument stay blocked on that instrument.

| Item | Surfaces | Blocked on |
|---|---|---|
| 68 hostile files | 2 | the corpus and the named bound |
| 69 every written file verified by the reader | 1, 2 | nothing named |
| 70 extraction round trip | 2, 4, 5 | nothing named |
| 71 torture document | 1 to 17 | a review by eye of the expected file |
| 72 determinism | 1 | a second platform that runs the tests |
| 73 disabled rasterizer tests | 1, 3, 5, 11, 13 | a rasterizer in the package |
| 74 conformance | 8 | a validator, or per rule files |
| 75 undrawn emoji and symbols | 5, 16 | nothing named |
| 76 complex scripts | 4 | example strings per script |
| 77 font licences | 3 | nothing named |
| 78 performance | all | measured release rows |
| 79 Apple counterpart | all | a corpus differential |
| 80 literate algorithms | all | worked examples |
| 81 documentation | public API | the symbol list |
| 82 released MathTypeset | 10 | a MathTypeset release |
| 83 gaps found by TileDown | 6, 7 | the documents that fail |
| 84 not-verified list | all | 73 and 74 |
| 85 platforms and release | all | runners for Linux |
| 86 freeze | public API | 67 |
