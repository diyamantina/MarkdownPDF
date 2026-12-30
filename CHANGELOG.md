# Changelog

All notable changes to MarkdownPDF are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `\widehat` and `\widetilde` are as wide as what they stand over, and the sign of a root is the one of the font. Both were drawn as the ordinary hat and
  tilde, and the root from straight lines.
- `\middle` between `\left` and `\right` draws a bracket as tall as the outer two. A formula with it was shown as its source.
- The words the library adds are in the language of the document: "Footnotes", "Page 1 of 3", "Table of Contents", the colophon, and what a
  reader hears for a task, a cover, a chart or a diagram. English and Croatian are built in. `Render.Options.words` takes your own for any
  other language.
- Source code is printed in colour. A block that names its language, as ```` ```swift ````, is coloured in 38 languages, among them Swift, shell, JSON,
  YAML, HTML, CSS, SQL, Markdown, C and its relatives, JavaScript with JSX, Python, and differences. Keywords are also heavier and comments slanted, so a
  page printed in grey can be read. `CodeSyntaxHighlighting.languages` lists every name. `CodeSyntaxTheme` has six more colours: types, functions,
  properties, attributes, and lines added or taken away.
- `MarkdownPDFCode` is a library of its own for the words of source code: `MarkdownPDF.Code.pieces(of:language:)` cuts a source into pieces of one kind
  each, for a web page or anything else that colours code.

- A note whose text is not drawn is reported: a second note with a label that is taken, and a note nothing refers to. `renderWithReport` lists them in
  `Report.lostNotes`, with the label, the source, the position and the first words. They disappeared without a word.

- A picture within a line, a heading, a table or a note is drawn there, no higher than the line, as a figure with its words. `[Image: ...]` was printed.
- A picture that is not drawn is reported: one on the web, one whose file cannot be read or is no JPEG or PNG, and one in a quotation, a list or a table of a note.
  `renderWithReport` lists them in `Report.lostPictures`, with the reason, the words, the address and the place. The words were printed and nothing was said.
- A picture can be given as bytes: `Input.Source(markdown:images:)` takes them by address. They come before the folder and also serve an address on the web.
- A render can be stopped: in a cancelled task `render` and `renderWithReport` throw `CancellationError`.

### Fixed

- In several sources rendered as one, a note finds the notes it refers to in its own source. It looked in the last one and printed `[^m]`.
- The reader opens a PDF whose compressed streams lost their last byte, an end of line that another program left out of `/Length`. The checksum has to
  prove the byte; any other damage is refused as before. `structureIssues(in:)` names each such stream.
- A comment or a tag inside a line keeps its stars, underlines and backticks: `<!-- func append<T>(_ value: T) -->`. They were read as emphasis or code and
  lost. A tag may go over the end of a line.
- A note that only another note refers to is drawn, after the others. It was on no page.
- `*`, `_` and `~~` pair by the rules of CommonMark 0.31.2. `snake_case_name` lost its underscores, `two * three * four` its stars, and
  `***both***` was drawn with stars. Markers with a space beside them, as in `** bold **`, no longer make bold: they stay in the text.
- A picture inside a link is drawn, and the link covers it: `[![Buy the book](button.png)](https://example.com)`. It printed its Markdown on
  the page. When the picture cannot be drawn (it is on the web, or missing), or stands among other words, its words are the text of the link.
- Links and pictures are read by the rules of CommonMark 0.31.2. Words in parentheses, as in `[sic](see there)`, are no link any more.
- The box of a task says its state: `[x]` or `[ ]` is in the text of the page, so it is copied, searched and read, and in a tagged PDF its label
  says "done" or "not done". A numbered task, `1. [x] one`, shows its box; it was left out.
- A line break is drawn where the writer asks for one, with two spaces or a backslash at the end of a line. The lines ran together, and the
  backslash stood in the text.
- A line that goes on with a list item or a quote stays in it without an indent or a `>` of its own. It stood after the list or the quote.
  A list nested by a tab is nested. Headings of level 4 to 6 no longer need an empty line before them.
- Links and pictures by reference, `[text][name]` with `[name]: address`, work, and the definition leaves nothing on the page.
- The text after a table has the same space above it as the text before has below. It stood close under the table, and at large sizes, as on a
  slide, the letters were drawn over its border. A PDF changes when something
  stands below a table in it.
- A fraction, a root or any other part of a formula that is drawn as a box is part of the link it stands in. It could not be pressed, and a link
  with nothing else in it was lost.
- The text after a rule, `***`, keeps clear of it at large sizes. At the usual 11 points nothing moves.
- A rule may be written with spaces, `* * *`. It was drawn as a list in a list.
- A heading marked by a line of `=` or `-` below it may have several lines, and one sign is enough.
- A year or a version at the start of a wrapped line, as in "iOS" and below it "12. It was new", stays in its sentence. It began a list.
- A list item may be empty, and `-` followed by `+` begins another list, as does `1.` followed by `1)`.
- A block of code fenced by four backticks can show three. The inner fence ended it, and the rest was read as Markdown. The indent of the fence
  is no part of the code.
- With `ignoreHTMLComments`, a comment after a block of code that a list item or a quote ends, after signs that only look like a fence, or
  after a lone backtick in a heading is removed. It was printed.

- A PDF is made about six times as fast, and a long tagged one takes the time of its length: a list of 8000 items takes 0.9 seconds and tagged 1.7, it was
  5.4 and 22. The files are the same.
- A line with Hebrew or Arabic and something else in it has the right order. "1,234" in a Hebrew sentence was drawn as "234,1" and "hello world" as
  "world hello"; a line with bold text, a link, code or a formula was not ordered at all. The whole algorithm of Unicode 17 is in place (UAX 9), and
  each line of a paragraph has the direction of the paragraph. Lines of code are ordered as well. Documents without such letters are the same.
  What is missing: the entries of the contents and of the index stand at the left, and the columns of a table run from left to right. No reader of Hebrew or Arabic has looked at the pages yet.
- Lists, quotes and footnotes in Hebrew or Arabic begin at the right: the bullet, the number with its full stop at the left of it, the box of a task and the
  bar of a quote. They stood at the left margin, away from their text. One list has one side, that of most of its items.
- A control of direction that is open at the end of a line, an override for example, goes on in the next line of its paragraph. It ended with its line.
- A mark of direction, such as U+200F, no longer stops a document with Hebrew or Arabic in it, and is not drawn in any other.

- Characters written by their names or numbers, `&copy;` or `&#169;`, are the character, in texts, addresses and titles. They stood on the page as they
  were written. `&lt;b&gt;` is the text `<b>` and never a tag.
- An address that would run something, `javascript:`, `vbscript:` or `data:`, is no link. Its words are drawn as text.
- An address in angle brackets is a link when a reader can go there: `<https://a.b>`, `<a@b.c>`, `<tel:1>`. `<doc:Article>` and `<std::vector>` stand
  as they are written.
- A heading that ends in a word with a number sign, as "C#", keeps the sign, and a mail address in angle brackets is a link to it.

- A block of code may be marked by its indent of four spaces or a tab. Its lines ran together into a paragraph. A list, a table or a fence that is
  set in as a whole stays what it is.
- A note goes on over an empty line when its next paragraph is set in. Its second paragraph stood in the text.

### Upgrade note

- Code is coloured by default now. `CodeSyntaxHighlighting.disabled` draws it in one colour as before. Lines, pages and the copied text are the same
  either way. In your own `CodeSyntaxTheme` the new colours follow the ones you set.
- `TableOfContents.title` and `Index.title` are empty unless you set them, and the page has the word of its language then. They were "Table of
  Contents" and "Index"; an English document looks as before.
- Text right under a list item or a quote, with no empty line between, belongs to it now, as on a web page. Put an empty line before it to
  keep it apart.
- A list right under a line of text needs an empty line before it when it starts with another number than 1 or stands four columns in. Without
  one it is text of the line above, as on a web page.
- Text set in by four spaces or a tab after an empty line is a block of code, as on a web page. Text that is set in for its looks alone loses
  its spaces, or is written as a quote.
- An address with a space is no address: write `%20` for the space, or put the address in angle brackets, `![a](<my file.png>)`.

### Changed

- Formulas have the sizes of TeX: the parts of a displayed fraction and the content of a root are as large as the text, the parts of a
  fraction in a line are scripts, and scripts have two sizes. Pages with such formulas change.
- Tall brackets in formulas grow with what stands between them and are drawn with the tall forms of the font, so their strokes are as thick
  as the text asks. A bracket joined from pieces is one filled shape and reads as one character. Pages with such brackets change.
- Colour emoji are drawn at the size of their text. Their scale was rounded to three decimals, which made them up to several percent too
  large or too small. Pages with colour emoji change.
- A PDF with formulas holds the glyphs it shows of the math font and no longer the whole font: a page with one short formula has 3.5 KB
  and had 736.5. The same holds for every other font of that kind (a CFF font whose glyphs have names). The pages look the same and
  read the same. A font with a glyph that cannot be rewritten still goes out whole.
- An embedded TrueType font holds the nine tables the PDF standard names and no longer its layout, kerning, name and colour tables: a page
  with one line of text in DejaVu Sans has 6 KB and had 149, a page with one emoji 17 and had 396. The pages look the same and read the same.
- The hints of a CFF font stay in its subset.
- The formula typesetter, MathTypeset, names its types by area (`MathTypeset.Syntax.Node`, `MathTypeset.Layout.Engine` and so
  on). This package follows the new names inside; none of its public symbols names a MathTypeset type.

### Changed (breaking)

Every public type is now nested as `MarkdownPDF.<Area>.<Name>`. There are no aliases for the old names.

| Old | New |
|---|---|
| `MarkdownPDFRenderer` | `MarkdownPDF.Render.Engine` |
| `MarkdownPDFError` | `MarkdownPDF.Render.Failure` |
| `PDFOptions` | `MarkdownPDF.Render.Options` |
| `PDFOptions.TaggedPDF` | `MarkdownPDF.Render.Options.Tagged` |
| `PDFColor` | `MarkdownPDF.Style.Color` |
| `PDFDocumentReader` | `MarkdownPDF.Inspect.Reader` |
| `MarkdownSource` | `MarkdownPDF.Input.Source` |
| `MarkdownParser`, `MarkdownBlock`, `MarkdownInline`, `MarkdownDocument`, `MarkdownMath` | `MarkdownPDF.Input.Parser`, `.Block`, `.Inline`, `.Document`, `.Math` |
| `MarkdownPDFMacRenderer` | `MarkdownPDF.Mac.Renderer` |
| `MarkdownPDFLinuxRenderer` | `MarkdownPDF.Linux.Renderer` |
| `ResumeDocument` | `MarkdownPDF.Resume.Document` |
| `ResumeMarkdownTemplate` | `MarkdownPDF.Resume.Template` |

### Added

- With math typesetting on, `\boxed` draws a frame and `\textcolor` draws in the named colour, on a line of their own and
  inside a line of text. A formula with either was printed as its source.
- `structureIssues(in:)` also names every object that nothing reaches from the trailer.
- Every file the tests render can be checked from its bytes (`scripts/check-written-files.sh`, part of the heavy run):
  structure, font widths, those of CFF fonts included, and the glyphs each font subset holds against what the pages show.

### Fixed

- The package builds on Linux again: one Mermaid expression took the compiler too long to type-check.
- The reader put strings shown one after another on a line at the same place, and left out character spacing, word spacing, horizontal scaling and the
  numbers of a `TJ`. A file that places its letters in small pieces read as `d u ri n g`. Text now stands where the page shows it, in `runs` and `words`.
- The reader reads the text operators `T*`, `'` and `"`, and the leading they use (`TL`, `TD`). A page with one of them could not be read at all.
- The reader gave a line of unpointed Hebrew with a space after every letter. Its words and lines are whole.
- The reader gave Arabic and pointed Hebrew backwards. A file now marks what it draws from right to left (`/VisualOrder`),
  and the reader returns reading order. A file written by an earlier version has no mark and reads as before.
- The reader no longer crashes on a link whose `/StructParent` no integer holds, and a damaged or hostile file can no
  longer make it take unbounded memory or time. What one read decodes, goes over and fills in is bounded by the size of
  the file, under fixed ceilings (the numbers are in `Docs/oracle.md`, section 2); a font that pages share is read once.
  A file over a bound ends in a `ReadError` that says which.
- In a tagged PDF every inline formula is one `Formula` element that holds what the formula drew, with its spoken form
  as alternative text and as `ActualText`. A formula drawn as text, such as `$x^2$`, had no element, a mixed one such as
  `$x = \frac{a}{b}$` named only its fraction, and the element of a fraction held nothing. Untagged output is unchanged.
- The points of a line chart with `categories` stand over their names. They ran from one end of the plot to the other,
  so the first and last were half a band away from their own name.
- The numbers along a chart's axis are no longer rounded away from their gridlines: an axis of small values read
  `0, 0, 0`, and one from 10.05 to 10.2 wrote `10.1` twice.
- The legend of a chart with axes and no `title` stands above the plot. Its swatches lay inside the plot, and the legend
  ran into the `y-label`.
- In a tagged PDF the words of the `callout`, `cta`, `hero`, `cards`, `pill`, `timeline` and `kpi` tiles were behind one
  `Figure` with a short description, so a screen reader never read them. They are now paragraphs, links and, for cards,
  timeline events and figures, lists; the boxes, rails and arrows are artifacts. What the page shows is unchanged.
- With math typesetting on, a formula in the text of a `callout`, `cta`, `hero` or `cards` tile was printed as its
  source. It is now typeset and tagged as in a paragraph, and a document whose only formula is in such a tile loads the
  math face.
- A `cta` tile with `width` or `headingLevel`, a `hero` with `imageWidth` or `imageHeight`, and `cards` with an image
  description, an image size, an icon or an `id` were printed as their source, though the web page takes those lines.
  They are drawn, and the lines are not used in print.
- A chart or a Mermaid pie whose title is wider than the page was printed as its source. The title is wrapped and the
  chart is drawn. The legend of a bar, line or scatter chart is below the last line of the title.
- A `flow` tile running right with more boxes in a column than a page holds was drawn off the bottom of the page. It is
  scaled to the page, as a flow running down is.
- A vector, hat, tilde or bar inside a sentence printed as its spoken form (`vec(v)`). It is drawn over the letter. With
  the bundled math face the accents, in a sentence and in a formula of its own, stand just above their letters; a hat
  stood far above them.
- A damaged or hostile PDF with a number no machine integer holds, or a width table or character map naming millions of
  codes, ended the process in `PDFDocumentReader`. It is now refused with an error. The same check covers 32 bit values of
  fonts and PNG files on wasm32.
- A heading stayed at the foot of a page when the image or `flow` tile under it moved to the next page. The heading
  goes with it, and a picture too tall to share a page with its heading is scaled to the room under it.

## [0.20.0] - 2026-12-07

The source address, subject and keywords of a document, links as structure elements in a tagged PDF (a link that wraps is one element), TeX
glyphs for typeset formulas, a flow that runs down, and fixes for link addresses, autolinks on a line of their own, and the text strings and
XMP packet of the file. The limits of the library stay as listed in `Docs/NOT-VERIFIED.md`.

WebAssembly: the engine builds for `wasm32-unknown-wasip1` as a dependency (Swift 6.3.3 SDK), and under wasmkit `scripts/check-wasm32.sh --run`
renders nested lists and quotes, a plain page, tagged links, a chart with numbers above 2^31 and the glyph pages, with a 4 MiB stack; with a
64 KiB stack 12 of its 13 checks trap, so link the module with a larger stack. Linux: the engine library compiles for Linux (static SDK,
x86_64) as a dependency; the Linux test target was not built and no test ran on Linux.

### Added

- `PDFOptions.sourceURL`, `subject` and `keywords`: the address a document was made from (Info `/Source`, XMP `dc:source`), its
  subject (`/Subject`, `dc:description`) and its keywords (`/Keywords`, `pdf:Keywords`). Unset, the output is byte for byte
  unchanged (210 files of the corpus compared before and after). `PDFDocumentReader` reads the three back.
- In a tagged document a link is a `Link` structure element inside its block: the marked content of the link text, and one object
  reference to one link annotation over the link's words on a line. The annotation carries `/StructParent` and the parent tree maps it
  to the element (ISO 32000-1, 14.7.4.3, 14.7.4.4, 14.8.4.4.2). A link that wraps over lines of one page is one element with one
  object reference, and its annotation gives the active area of each line in `/QuadPoints`; a link that crosses a page break is
  one element for each page (a known limit). Untagged output is byte for byte unchanged; of 42 tagged corpus files 12 change, all
  with links, and their text is equal. `PDFDocumentReader` reads the object references (`StructureElement.annotations`), each
  link's `structParent` and `quadPoints`.

### Changed

- Typeset formulas use TeX's glyphs: a variable is math italic, a typed `-` is the minus sign, lowercase Greek is italic;
  digits, function names and `\text` stay upright. With the bundled faces (or none given) every formula now uses the math
  face, also one of plain letters; with text faces of your own, or the font-backed math profile, a formula that needs no
  symbol stays in them. Copying or searching gives the typed letters; the minus sign copies as the minus sign. The italic
  correction is not applied, so an accent or a script on a slanted letter may sit a little off.

### Fixed

- The address of an inline link or image may hold a balanced pair of parentheses, a backslash before a parenthesis, or stand in angle
  brackets (CommonMark 0.31.2, section 6.3). It used to end at the first `)`, keep the backslashes and keep the brackets. The Markdown
  reader is the package ExtendedMarkdown (revision 7128d76 or later); addresses it did not accept before are read as before. The 210 files
  of the corpus are byte for byte unchanged.
- An autolink (`<https://...>`) on a line of its own, at the start of a paragraph, in a list item or in a quote, is a link. It used to be read
  as an HTML block and drawn as raw text, brackets included, with no link annotation. An HTML block now starts by the seven start conditions
  of CommonMark 0.31.2, section 4.6 (ExtendedMarkdown, the revision that holds `Block.HTMLStart`). The 210 files of the corpus are byte for
  byte unchanged.
- A link's URI action is 7-bit ASCII, as the specification asks: an address with a letter outside ASCII is written with that
  letter percent-encoded as UTF-8 (`%C3%A9`). It used to be written as one Latin-1 byte, and a letter outside Latin-1 as a
  question mark. The text on the page is unchanged, an address that is already encoded is not encoded twice, and the 210
  files of the corpus are byte for byte unchanged.
- The XMP packet is well formed XML whatever the texts hold: a character XML 1.0 does not allow (a control such as U+0001, or
  U+FFFE and U+FFFF) in the title, author, subject, keywords or source address is left out of the packet. It used to be written as
  it was, which made the packet invalid. The 210 files of the corpus are byte for byte unchanged.
- The text strings of the file (the Info entries, outline titles, alternative texts) hold no control character, so they agree with the
  XMP packet: a character XML 1.0 does not allow is left out, and U+007F too where the text is written as PDFDocEncoding. Before, a
  control read back as a question mark, and U+0018 to U+001F, which PDFDocEncoding defines as accents (ISO 32000-1, Table D.2), as an
  accent. Tab, line feed and carriage return stay.
- The PDF reader refuses a file whose arrays and dictionaries nest deeper than 64 levels, as malformed. It used to
  recurse without a limit, and a deep enough file ended the process.
- The PDF reader also refuses a page tree, structure tree or outline deeper than 128 levels, and a stream length that
  needs itself.
- The math face is read through its full character map, so characters above U+FFFF are found in it.

### Added

- A flow tile takes `direction: down` (or `right`, the default). Running down, the picture is centred on the page, a layer is a line of 200 by 48 boxes centred in the picture and the arrows go from the bottom of a box to the top of the next, by the same closed form as the TileDown page (`Fixtures/flow-layout.txt`). The picture is scaled by one factor to fit both the width and the height of a page, and stays on the page of its title. A limit: a long chain is made small to stay on one page (thirty nodes in a row come out at about a third of their size on A4, sixty at about a sixth, which is too small to read); it is not split over pages. A flow without the line is byte for byte what it was.

## [0.19.0] - 2026-11-25

Formulas in the structure tree, decorative pictures, TeX math spacing and better Mermaid links. The limits of the library
stay as listed in `Docs/NOT-VERIFIED.md`: page appearance and PDF/A and PDF/UA conformance are not verified by the tests.

### Added

- A display formula in a tagged PDF is a `Formula` structure element whose alternative text (`/Alt`) is its spoken, linearized form (the same text already written as `/ActualText` over the drawn glyphs), as PDF/UA-1 7.7 (Matterhorn checkpoints 17-001 and 17-002) and WCAG 2.2 1.1.1 ask. A formula the math parser refuses is still drawn as its source text in a paragraph, with no `Formula` element. Untagged output is unchanged.
- An inline formula drawn as a box (a fraction, a root: it has no text of its own) in a tagged PDF is a `Formula` structure element inside its paragraph, with the spoken form as its alternative text, in reading order with the paragraph's words. An inline formula drawn as text (a matrix, simple symbols) is already read as that text and is not tagged separately.
- A picture with no text alternative and the title `decorative` (`![](chart.png "decorative")`) is an artifact in a tagged PDF: it is drawn, and it has no figure element, so assistive technology skips it (WCAG 2.2, 1.1.1; PDF/UA-1, 7.3). A picture with any text stays a figure that carries it, and a picture with empty text and no marker stays a figure, so nothing is hidden by accident. The marker is the exact title `decorative`. Untagged output is unchanged.

### Changed

- A build of the package and its tests from scratch prints no compiler warning (#89). Twelve warnings are gone: nine `try` written before a call that cannot throw (one in `Sources/`, eight in tests, one of them inside an `#expect`), one value never used in the Mermaid edge routing (`Sources/`), and two `var` never mutated (tests); no behaviour changes (the 1020 tests pass and the 210-PDF corpus is byte-equal apart from the changelog's own renders). `scripts/check-warnings.sh` builds from scratch in a scratch folder and fails on any warning in `Sources/` or `Tests/`, including a warning inside a macro expansion; the heavy run calls it, the pre-push hook runs its self-test.
- Math spacing now follows the TeX atom rules. The package MathTypeset, which MarkdownPDF depends on by branch `main`, now classes the atoms of a formula (ordinary, operator, binary, relation, opening, closing, punctuation, inner) and puts the space of the TeXbook between them (thin 3, medium 4 and thick 5 mu, one mu being 1/18 of the font size); a typed space in a formula is ignored, as in TeX; the content of a script has no conditional space. No line of MarkdownPDF changed. In the 210-PDF corpus exactly 5 PDFs change, all in the option set that turns math on (`math-formulas`, and the showcase documents 01, 02, 04 and 08), in positions only: the page counts and the extracted text of each are equal, read with the library's own PDF reader. A limit, said plainly: inline math in running text is not spaced by this change; the glue reaches display math only. Which path draws inline math in running text is not traced (UNVERIFIED). The record is `Knowledge/math-spacing-baseline.md`.
- The Markdown reader (the block and inline parser, the trees it builds, the math span and the HTML comment stripper: 7 files) moved to the package ExtendedMarkdown (`https://codeberg.org/MarkdownPDFHQ/ExtendedMarkdown`), which MarkdownPDF now depends on by branch `main`. Every name MarkdownPDF published for these types is kept as a type alias (`MarkdownParser`, `MarkdownBlock`, `MarkdownInline`, `MarkdownDocument`, `MarkdownMath`): the same types, nested types, initializers and cases, so a client compiles unchanged. A PDF is byte for byte what it was: a corpus of 210 PDFs (42 documents under 5 option sets) written before the move and after it is equal, file by file, with ExtendedMarkdown at revision 167ba2c. The three test suites of the parser moved with it; the render half of one test stays here (`LinkTrailingQuoteRenderTests`) and a compile test names every old public name (`CoreAliasTests`).

### Fixed

- A Mermaid link between two nodes of different layers meets the sides that face along the flow: it leaves the middle of the bottom edge and enters the middle of the top edge in a top-down diagram (right edge to left edge in a left-to-right one), however far to the side the target lies. The sides were chosen by the larger distance between the two centres, so a child far to the side of its parent was reached from the parent's flank and entered through its own flank, with the arrowhead on the side of the box. Two nodes of one layer are joined across the flow as before. Every PDF with such a diagonal link changes, in the strokes of that link only.
- A second Mermaid link between the same two nodes (the way back of a loop, `A --> B` and `B -.->|again| A`) is no longer drawn on the line of the first, where its label covered both and only the two arrowheads showed. It bends into an arc, and its label sits on the arc with its ground 6 pt clear of the first link's line (above a level line, beside an upright one); each further link between the two is lifted by the same amount again. A limit: when the arc fits on neither side of the line inside the diagram, the link stays straight as before. Every PDF with such a pair changes, in the strokes and the label of the later link only; in the layout golden of the tests that is the `cycle` diagram.

## [0.18.6] - 2026-11-24

A patch release: a document nested very deeply no longer ends the process. The limits of the library stay as listed in `Docs/NOT-VERIFIED.md` and in
`whole-set-report.txt`.

### Fixed

- A document with block quotes or lists nested deeply no longer ends the process (#88). The parser keeps 32 levels, but a list of 33 levels overflowed the stack of a pool thread in the layout. The layout now lays out 16 levels of quotes and lists; a quote or list deeper than that is drawn as one paragraph of its text, with its words kept. The test renders on a thread of 384 KB: the unfixed layout ends the process there, the guard does not.

## [0.18.5] - 2026-11-24

A patch release: a chart label that stuck out of the page. The limits of the library stay as listed in `Docs/NOT-VERIFIED.md` and in
`whole-set-report.txt`.

### Fixed

- A tick label of a chart's axis no longer leaves the chart or the page (issue 64). The x axis of a line chart with numeric x values drew the ticks of
  the rounded range although the plot spans the x values only: with x from 1 to 16 it drew the ticks 0 and 20 outside the plot, the label "20" past the
  right edge of the page and the label "0" left of the chart's frame. Only the ticks inside the range are drawn now (5, 10 and 15 there); the line and
  its points are where they were. Also, on the x axis of a line or scatter chart a label that would pass an end of the chart's frame is moved inward to
  that end, and a label that then comes within 4 points of the moved one is not drawn (its gridline stays); and the column of the y axis grows past its
  68 points for a label that would otherwise start left of the frame. A chart whose tick labels lay inside the frame and whose ticks lay inside the plot
  is drawn byte for byte as before.
- The note of 0.18.0 on the 24 emoji entries that no open face has yet now says what they are: 9 new single emoji of Unicode 18.0, 10 skin tone
  variants of them and the 5 bare skin tone components. Only the wording changed.

## [0.18.4] - 2026-11-23

A patch release: two drawing faults found in the pictures of a published article.

### Fixed

- A Mermaid edge into a rounded node (a stadium, a rounded box, a decision) that comes in on a diagonal now ends where it meets the node's outline, not at
  the middle of the side of the node's box. Before, the last part of the edge ran inside the outline, and the node's fill painted over it and over its
  arrowhead: the arrowhead of the last edges of two diagrams was missing. The cause is older than 0.18.3 (it needs a rounded shape and a diagonal edge, and
  the highlight colours only made it plain). An edge into a rectangle is drawn exactly as before.
- In a chart with several series the swatch of an entry no longer paints over the end of the name before it: the space between two legend entries holds the
  swatch and its gap (at least 16 points; three spaces left it over the previous name by about 7 points in the chart "What the feed costs at 100,000 rows").

## [0.18.3] - 2026-11-23

A minor release: Mermaid `classDef` and `class` are drawn, and what the engine does not draw is reported by name.

### Added

- `classDef NAME fill:#rrggbb,stroke:#rrggbb,stroke-width:Npx,color:#rrggbb` and `class A,B NAME` (also `#rgb`, several class names, several classes on a
  node, the later one winning a property): the fill, the stroke colour, the stroke width (one CSS pixel is 0.75 point) and the text colour are drawn on the
  nodes of the class as the author gave them. A node with no class is drawn exactly as before.
- `MarkdownPDF.Render.Report.diagramNotes` and `MarkdownPDF.Render.Report.DiagramNote`: a `classDef` property the engine does not draw (`font-weight`), a
  value it cannot read, a class or a node that a `class` line names and that does not exist, and a text colour below the contrast ratio of 4.5 on its fill
  (WCAG 2 level AA) are reported by name, with the diagram and the line. The diagram is still drawn and the author's colours are never changed. With
  `undrawnCharacters` set to `.fail` a note throws, naming it: the report is empty only when no character is undrawn and no diagram has a note.

## [0.18.2] - 2026-11-23

A patch release: the closing-mark fix of 0.18.1 cut a whole identifier in a narrow cell; the mark now hangs instead.

### Fixed

- A closing mark that touches an inline code span and does not fit on the line now hangs past the measure, by at most the padding of its table cell (less
  half a point, so never to the border), and the unit before it stays whole: `CATransform3D.` in the swiftui-3d-is-flat table cell is one word, where 0.18.1
  cut it into `CATransform3` and `D.`. An identifier that fits the cell alone is never cut. A mark too wide to hang (`?`, `!`, `)`) still takes the piece
  before it to the next line, and its last character when the piece is alone on its line. The cell is the test case; the identifier is measured whole by a
  sweep of every right margin from 54 to 329 points without the mark, and with a full stop, a comma and a semicolon it must stay one word at every one.

## [0.18.1] - 2026-11-23

A patch release: the closing-mark rule of 0.18.0 covered a cut by character only, and the case that was seen in a real table was another path.

### Fixed

- A closing mark (a full stop, a comma, a closing bracket) that touches an inline code span no longer stands alone on the next line when the span ends a
  line: the span goes to the next line with it (and, when the span is wider than its cell and cut by character, its last character does). The
  swiftui-3d-is-flat table cell `initializable from CATransform3D.` is the test case; seven marks are swept over every right margin from 54 to 329 points.

## [0.18.0] - 2026-11-22

A minor release: the bundled colour emoji face is replaced by a newer one and more of Unicode is drawn; nothing is removed and no API changes.

Notice: Emoji graphics are Twemoji, Copyright 2020 Twitter, Inc and other contributors, used under CC BY 4.0
(https://creativecommons.org/licenses/by/4.0/). Changes: converted to layered glyph outlines in a COLR font. The compiled font is a build by a third
party whose repository states no licence of its own for it; its name table carries no licence field and its embedding flag allows preview and print
embedding, which a PDF is.

### Changed

- The bundled colour emoji face is Twemoji 17.0.3 (a COLR version 0 build, Emoji 17.0; the art is CC BY 4.0, text in `Fonts/LICENSE-Twemoji.txt`),
  replacing the older Twemoji.Mozilla face. Of the 7210 entries of the whole-set oracle, 6708 are drawn (93.0 percent, 85.8 before), none is replaced by
  a wrong character, and the rest is named in `whole-set-report.txt`: 24 emoji entries (9 new single emoji of Unicode 18.0, 10 skin tone variants of
  them and the 5 bare skin tone components), and 478 symbols. (Corrected on 2026-11-24: this line said "24 emoji of Unicode 18.0 that no open face has
  yet", which the report does not say of the skin tone components.)
- A sequence is looked up in the face as written, fully qualified, and without its variation selectors, because faces key their ligatures on different
  spellings (the keycap, for one).

### Fixed

- A closing mark (a full stop, a comma, a closing bracket) no longer stands alone on a line after a word cut by character in a narrow table cell: the last
  letter goes to the next line with it.

## [0.17.0] - 2026-11-22

A minor release: a character that no face draws is reported and never replaced silently, and the emoji sequences are drawn. Both are additions with
defaults that leave existing output unchanged, except that a flag, a keycap, a skin tone pair, a joined emoji and a text-default emoji that no text face
has, which used to show the missing-glyph box, now show the emoji.

The measured number: of the 7210 entries of the whole set (every emoji sequence of the Unicode Consortium's `emoji-test.txt`, Unicode 18.0, and the
assigned code points of eleven symbol blocks) 2917 were drawn from a face before (40.5 percent) and 6185 are drawn now (85.8 percent); none is replaced
by a wrong letter. The 1025 that are left are named in `Tests/MarkdownPDFTests/Unicode/whole-set-report.txt`: 547 emoji newer than the bundled colour face
and 478 symbols of four blocks that the bundled text faces lack. A face for each is a later change.

### Added
- Emoji sequences are drawn. A flag, a keycap, an emoji with a skin tone, a joined emoji (a family, a heart on fire) and a subdivision flag are drawn from
  the bundled colour face as ONE glyph, by the face's own `ccmp` substitutions (2298 ligatures in the face, no new face and no new licence): the glyphs
  of the scalars go through the substitution lookups until one glyph is left. A sequence written without its variation selectors (the unqualified and
  minimally qualified spellings of unicode.org) is drawn too: it is fully qualified first. The text read back is the whole sequence, joiner and selector
  included. Two sequences that the face draws with one glyph (a kiss and its joined spelling, a keycap with and without its selector) share the glyph's
  text-extraction entry: the first wins and each one keeps its own `/ActualText`, so the render no longer stops with a conflict.
- An emoji written without its variation selector that no text face has (the bare desktop computer) is drawn from the colour face; one that a text face
  has stays text.
- The whole set, measured. `WholeSetCoverageTests` takes every emoji sequence of the Unicode Consortium's `emoji-test.txt` (Unicode 18.0, 2026-04-30; the
  file is in the tests with the Unicode License V3, which allows the copy with its notice) and the assigned code points of eleven symbol blocks (arrows,
  mathematical operators, miscellaneous technical, box drawing, block elements, geometric shapes, miscellaneous symbols, dingbats, Braille, supplemental
  arrows-B, miscellaneous symbols and arrows): 7210 entries, each DRAWN from a face or REPORTED by name, none replaced by a wrong letter. Before this
  change 2917 were drawn (40.5 percent), after it 6185 (85.8 percent), and 1025 are named in `Tests/MarkdownPDFTests/Unicode/whole-set-report.txt`
  with the class counts: the emoji the bundled colour face does not have (those newer than the face: 547 of the 1025) and the symbols of four blocks the
  proportional face lacks (478). The run takes minutes and is not in the default suite:
  `MARKDOWNPDF_WHOLE_SET=check swift test --filter WholeSetCoverageTests` (or `write` after a deliberate change); the report is the same on a second run.
- A character that no embedded face draws is reported, never replaced silently. `MarkdownPDFRenderer.renderWithReport(markdown:assetsBaseURL:)` (and
  the `sources:` form) returns the same bytes as `render` with a `MarkdownPDF.Render.Report`: each such character as written, its code points, the
  reason (`bundledFacesUnavailable`, `noEmbeddedFace`, `noFaceHasIt`) and how often the document writes it, in the order of first appearance.
  `PDFOptions.undrawnCharacters` set to `.fail` makes `render` throw `MarkdownPDFError.undrawnCharacters` instead, so a deployment that lost the
  resource bundle with the bundled faces (a package that ships the executable alone) fails loudly instead of printing `v` for a check mark.
  `MarkdownPDFRenderer.bundledFacesAreAvailable` says whether the bundled faces are found. The default is unchanged: `render` draws what the faces
  allow. The first public types in the namespace `MarkdownPDF.Render`; the older flat names migrate area by area.

## [0.16.1] - 2026-11-22

A patch release: one defect, with the test that states the rule for every character of a measured domain. No API change.

What was measured about it. A caller that gives no font at all (the case of a site generator that passes only the math option) already gets the
bundled faces from 0.16.0 whenever the document holds a character WinAnsi cannot hold, code blocks included, and then draws every character of the
domain below from a face; the arrow, the check mark and the package of a printed article come out right with 0.16.0. The hole that remained is a
caller that embeds the text faces and not the monospaced one.

### Fixed
- A symbol or an emoji in a code block is drawn, not replaced by a letter. A run whose own font is not embedded (the code of a document that embeds
  the text faces but no monospaced face) is written with the base-14 font, which holds WinAnsi only; every other character used to be folded to an
  ASCII stand-in, so the down arrow and the check mark printed as `v` and an emoji as `?`, and the text read back from the page had lost the
  original characters. Such a run is now split: an emoji the colour face can draw is drawn from it, a character WinAnsi cannot hold and the embedded
  proportional face has is drawn from that face, and the rest stays in the base-14 font as before. The width and the drawing share one split, the
  text layer keeps the original characters, and a document that embeds no text face is drawn exactly as before. A character that no embedded face
  has stays as it was (the stand-in); a named list of those characters is pinned by the tests.
- The test `SymbolOracleTests` states the rule for 62 characters (arrows, box drawing, Braille, check marks, emoji, the emoji presentation of text
  symbols, a flag, a keycap, a skin tone, a joined emoji) in a code fence, a code span and the body, with the code face embedded and not: each is
  drawn from a face that has it (the answer key is the cmap of the embedded faces and the colour face, read back from the bytes), or it is on the
  named list of those no face has.

## [0.16.0] - 2026-11-22

The PDF of a page now matches the page: the tiles are drawn, formulas use the real math font, emoji are drawn in colour, and the diagrams and
charts of the blog and the site print. No change breaks the API: `PDFOptions.omitUndrawableEmoji` and `PDFOptions.EmbeddedFonts.emoji` and
`.math` are additions with defaults, with one change of a default, named under Changed.

Known, for 0.16.1:
- Emoji sequences. A single emoji and an emoji with its variation selector are drawn. A joined emoji (zero width joiner) is drawn as its separate
  emoji, and the text read back from the page, or copied, has no joiner. Flags, keycaps and skin-tone pairs are not drawn yet: they show as the
  missing-glyph box, or are left out when `PDFOptions.omitUndrawableEmoji` is on (the enclosing keycap mark of a keycap stays a box even then).
- In a narrow table cell a full stop that follows a word cut at the end of a line can stand alone on the next line (a closing punctuation mark does
  not yet stay with the word before it).
- A character cut off a base letter in the glyph fallback (a combining mark the own face lacks) is drawn in the proportional face on its own; after a
  Braille glyph in a code block the following characters keep their own face but the column advance is that of the proportional face.
- An emoji face of the caller whose colour table is version 1 with no version 0 records draws as a gap; a Mermaid link that grazes the end of a node
  can need an arc too large to fit, and the diagram is then printed as source as before; the variation selector can reach the Arabic and Hebrew
  shapers in a mixed run; a composite glyph with scaled component offsets is not placed by the scale.

### Added
- Colour emoji. A single emoji code point, or one followed by the emoji variation selector, is drawn in colour: each layer of its glyph in
  the bundled Twemoji.Mozilla face is filled as a vector path in its palette colour, and the emoji is also one invisible glyph with its own
  `/ToUnicode` entry inside an `/ActualText` span, so copying and searching an emoji work in readers that ignore `/ActualText` (PDFKit, so
  Preview) as well as in those that use it. The line layout, its width and its height, is unchanged. `PDFOptions.EmbeddedFonts.emoji` takes
  another colour face (a TrueType font with `COLR` version 0 and `CPAL` tables). The `COLR`, `CPAL` and `glyf` tables are read by the package
  (Pure Swift). The face is Twemoji.Mozilla 0.7.0: the artwork is Twemoji by Twitter, Inc. and other contributors under CC BY 4.0, the build
  code is Mozilla's under the Apache License 2.0; both licenses are in `Sources/MarkdownPDF/Fonts` and credited in the README. Under a
  conformance profile no colour face is used. Sequences (flags, keycaps, skin tones, joined sequences) are a later step.
- The doughnut chart: `type: doughnut` (or `donut`) in a `chart` fence draws a pie with a hole, with the same `slice:` entries or one
  value series, the same legend and the same limits as a pie. The slices sweep `2 * pi * value / total`, clockwise from twelve
  o'clock; the hole radius is 0.55 of the outer radius. It was refused before, and the fence was printed as source.
- Mermaid flowchart node shapes: a rounded rectangle `A(label)`, a stadium `A([label])` and a decision diamond `A{label}`, beside the
  rectangle `A[label]`. A diamond is laid out twice the size of its padded text, so the text stays inside the outline. A shape that is not
  drawn (`((` circle, `{{` hexagon, `[[` subroutine, `[(` cylinder, `[/` slanted, `>` flag) is reported by its brackets and not drawn as a
  rectangle.
- ` ```tile callout `, ` ```tile cta `, ` ```tile hero ` and ` ```tile cards ` draw the tiles that are text in a box,
  with the lines of the same tile on a TileDown page. The text of each is inline Markdown (emphasis, code, links
  are kept). A callout is a tinted box with an accent bar, a title (Note by default) and a body; a call to action a
  bordered box with title, body and up to two buttons; a hero an eyebrow, a large title (a rolling word `{a|b|c}`
  shows its first word), a body and buttons; the cards a grid of one to three columns, each card with a badge, a
  title (a link when the card has one) and a body. A button is a rounded box whose label is a link (`[Label](url)`),
  the first filled and the second outlined. The pictures of a hero and of cards are not printed. A mistake is a
  refusal printed as a code block that says why.
- ` ```tile flow ` draws a dependency graph: rounded boxes in columns, outlined and tinted by their state
  (`running`, `waiting`, `blocked`, `done`, `failed`), joined by curved arrows with arrowheads, with the
  title above when one is written. The lines are those of the tile on a TileDown page (`title`, `edge: a -> b`,
  `node:` with `label` and `status`). The layout is a closed form shared with the page's SVG (a node's column is
  the longest path into it, its row its place among the nodes of its column; boxes 140 by 40 units, 60 across, 24
  down), pinned by one table of box coordinates tested in both repositories, and scaled by one factor to the
  page when the picture is wider than the measure. A cycle, a bad name, a label over 18 characters and the
  limits (60 nodes, 200 edges) are refusals printed as a code block that says why. Two drawing primitives,
  `drawRoundedRectangle` and `drawCurve`, join the page canvas.
- ` ```tile timeline ` draws dated events down a rail: `order` (ascending or descending), then
  `event`, `date` (a real calendar date, `YYYY-MM-DD`), `time` (`HH:MM`) and `body` for each
  event. Events are sorted by date and time, the written order holds for one moment, an event with
  no time sorts first on its day, at most 200 events; every mistake is a refusal printed as a code
  block that says why.
- Board tiles: a fenced block ` ```tile TYPE ` draws a status pill (`pill`), a progress bar
  (`progress`) or a row of figure cards (`kpi`). The lines of the body are the lines of the
  same tile on a TileDown page (`status: running`, `value: 37`, `max: 120`, `kpi: Open issues`),
  so a page and its print say the same thing. The state of a pill and of a bar is always printed
  as a word, never by color alone; the bar's fill is exact integer arithmetic in whole hundredths
  of a percent, rounded down (1 of 3 is 33.33 percent), with the count written as `37 of 120 (30%)`;
  a card's change is a drawn arrow, the word `up`, `down` or `flat`, and its text. A block the
  engine cannot draw (an unknown type, a missing line, a value above the total) is printed as a
  code block that says why, with its body, and nothing is guessed.

### Changed
- The default of `PDFOptions.documentStrings` is now `.unicode`. The outline (the bookmarks in a viewer's sidebar), the Info `/Title` and
  `/Author` and the alternate text of a tagged PDF were written as 8-bit text: a heading that starts with an emoji and holds an em dash showed
  in the sidebar with a question mark for the emoji and another letter for the dash. They are written as UTF-16BE text strings when they hold
  anything but ASCII, and read back whole; strings of ASCII only are byte for byte as before. To restore the 8-bit output of versions before
  0.16.0, pass `documentStrings: .winAnsi`.

### Fixed
- A layer of a colour emoji whose palette colour is translucent (a shadow, a highlight: 15 of the 1063 colours of the bundled face, alpha 38 to
  230) is filled with that alpha. The alpha was read and dropped, so such a layer covered the layers under it. The page selects a graphics
  state with the fill alpha (`ExtGState` `/ca`) for it; a page of opaque emoji has none.
- An emoji face given by the caller (`PDFOptions.EmbeddedFonts.emoji`) is kept when the document needs the bundled text faces (no text face
  given and a character outside WinAnsi). The caller's math face was carried over to the bundled faces and the emoji face was not, so the
  bundled Twemoji face silently replaced it.
- A character that the face of a run lacks is drawn with the bundled proportional face when that has it, instead of the missing-glyph box. The
  monospaced face has no Braille patterns, so the spinner of a command line tool (`U+2839`, `U+2827`) in a code block, a code span or a table
  cell was drawn as `.notdef`; the other characters of the run stay in their own face. A character that no bundled face has is still the
  missing-glyph box, and a run that needs no fallback is drawn as before.
- The legend of a pie and of a doughnut stays inside the chart box and the right margin. It draws `label value` but its column was sized from the
  labels alone, so a long label and its number ran past the box (the doughnut of the cupertino 1.6.5 article, a pie in the site's diagrams page: the
  entry ended 5 to 7 points beyond the margin). The column is now sized from the whole entries, and a label longer than the column (capped as before)
  is shortened with an ellipsis; its number never is.
- A table column is never narrower than its widest word when the widest words of all the columns fit the page together; when they do not, the
  widest floors are cut to one common level (water filling), so only the widest words are broken at all. A column had been capped at an equal
  share of the page, so a long identifier such as `CALayer.anchorPoint` in a five-column table broke inside the word (`CALayer.anchorPo` and
  `int`). A word that has to be broken is cut after a `.`, `/`, `_`, `-` or `:` or between a lower-case letter or digit and a capital
  (`CALayer.anchor` and `Point`); only a word with no such place in the part that fits is cut by character, as before.
- A Mermaid `subgraph` whose header is a bare title of several words (`subgraph After 1.6.5`) is drawn with that title. It was refused
  ("invalid subgraph header"). A header with a shape that is not drawn is still refused by name.
- A Mermaid link whose straight line would run through other nodes (a back edge over a row) bends around them as an arc, and its label
  sits on the arc, with the diagram made taller by what the arc reaches. A label wider than the gap between two neighbouring nodes lifts
  its link into an arc until the label clears both. Before, such a diagram was given up as source ("edge label ... collides with a diagram
  node").
- A quoted link label, `A -->|"text"| B`, is printed without its quotes, and may hold a `|` or a link.
- A Mermaid loop (`s --> g --> p --> l -.-> s`) is laid out from the node declared first. Layering started at the node with the smallest id, which
  scrambled the order of the steps.
- A Mermaid diagram whose left-to-right row is still wider than the page at the smallest scale is drawn top to bottom (right to left becomes
  bottom to top) instead of being given up as source.
- The text of a Mermaid node is centred in its box. A one-line label in a node of the minimum height sat about 4 pt high in a plain rectangle.
- A chart's y-axis title is now drawn above the plot, in a row of its own between the legend and the top gridline. It was drawn inside
  the plot, where the first bar and the axis line ran through it.
- A display formula now leaves room for the line after it: the next paragraph's baseline lies the ascender of its line plus a visible
  gap below the formula's lowest ink. Before, a sum's lower limit touched the next line, and a formula that fell at the top of a page
  touched the paragraph under it.
- An emoji that no embedded face can draw printed as an empty box, or as a question mark, and left a gap in the heading or
  list item it started. The new option `PDFOptions.omitUndrawableEmoji` (off by default, so the text stays as written and
  extractable) leaves such an emoji out, with the space that set it apart, so the words around it read as written. A missing
  glyph that is not an emoji (a script the faces lack) is still shown as the face's missing-glyph box, and under a
  conformance profile nothing is dropped. An emoji the bundled colour face can draw is drawn, not left out: the option affects only an emoji no face can draw.
- A typeset formula with a symbol the base fonts lack (an integral, an infinity, a Greek letter, a relation, a sum) was
  spelled out in words ("int", "infinity", "pi") in a document that had no other text outside WinAnsi. Formulas are now
  drawn with the Latin Modern Math face bundled with the package (the math font the TileDown site draws its formulas
  with, GUST Font License), used for formulas only: the text stays on its own faces. A formula that needs no symbol keeps
  the base fonts, and a document that does not typeset math is unchanged. A caller can give its own math face with
  `PDFOptions.EmbeddedFonts.math`.
- The draft issue file `issues/new-draw-an-svg-picture-...md` committed by mistake with the tile tests is removed.

## [0.15.0] - 2026-11-16

### Added
- Mermaid flowcharts support `subgraph id["Title"] ... end`, with `direction` inside
  it. A group is drawn as a titled frame around its nodes, laid out in its own
  direction, and takes part in the outer layout as one item. A link may join a node
  inside a group, a node outside, or a group. Subgraphs do not nest.
- Mermaid flowcharts support the plain link `A --- B` (and longer forms), the dotted
  plain link `A -.- B`, the longer arrow `A ---> B`, and the invisible link `A ~~~ B`,
  which only shapes the layout.

### Changed
- A Mermaid diagram taller than the page is shrunk by the same steps as a too-wide one,
  and falls back to its source only when it does not fit at the smallest size.
- Ids written without spaces, `a---b`, are read as a plain link, as Mermaid reads them.
  Before, they were one id with hyphens.

### Fixed
- A quote in a Mermaid label opens a quoted label only straight after `[`. A stray
  quote in an unquoted label, as in `A[5" disk] --> B[6" y]`, is a plain character, so
  it no longer hides the arrow that follows it. An unclosed quote or bracket on a line
  that holds an arrow is reported as unsupported.

## [0.14.2] - 2026-11-16

### Fixed
- The dependency on MathTypeset is a version requirement again (`from: "0.7.0"`).
  Release 0.14.1 declared it as `branch: "main"`, and SwiftPM does not resolve a
  tagged release that depends on a branch, so no package could use 0.14.1. Use 0.14.2.

## [0.14.1] - 2026-11-16

### Fixed
- A Mermaid flowchart that chains arrows on one line, `A --> B --> C`, was read at the
  first arrow only, so the rest of the line became the label of the second node: the
  PDF showed a box holding `B"] --> C["...` and no third node. A chain now gives one edge
  for each neighbouring pair, each keeping its own `|label|` and its solid or dashed
  line. An arrow inside a quoted label or inside brackets stays label text.
- The HTML line break in a Mermaid label, `<br>`, `<br/>` or `<br />`, was printed as
  text. In a node label it now starts a new line, and each line is wrapped to the node
  width on its own. In an edge label it is a space.

## [0.14.0] - 2026-11-14

This release changes the output of existing documents in two places, both listed under
Fixed: lines now fill the measure, so text can reflow and page counts can drop, and the
resume template shows the email address. Everything under Added is off by default.

### Added
- `PDFOptions.documentStrings` chooses how the strings a reader shows outside the page
  are written: the Info `/Title` and `/Author`, the outline titles and the alternate
  descriptions of a tagged PDF. The default, `.winAnsi`, writes them as before, so
  existing output is unchanged byte for byte. `.unicode` writes a string that is not
  plain ASCII as a UTF-16BE text string with a byte order mark, so a name such as
  `Mihaljević` no longer reaches the outline and the title bar as `Mihaljevi?`. A string
  of ASCII only is written the same way in both modes.
- `PDFOptions.keepTogether` (`PDFOptions.KeepTogether`, an option set of `.listItems` and
  `.sections`) keeps a unit on one page when it fits on one. A list item, with its marker
  and any nested list, or a heading with the blocks under it up to the next heading,
  moves to the top of the next page instead of breaking where the page ends. With
  `.listItems`, a heading directly above a list stays with the list's first item. A unit
  taller than a page breaks as before. The default is empty, so existing output is
  unchanged byte for byte, and a document in which no unit meets the end of a page
  renders the same bytes with the option set.

- `PDFDocumentReader` reads a PDF this engine wrote back into Swift values: the pages and
  their sizes, the text of each page as positioned runs and as lines, the Info title and
  author, the outline with levels and pages, and the link annotations with their
  rectangles and targets. It reads plain and `FlateDecode` streams, the base fonts and
  embedded fonts through their `/ToUnicode` maps, and `/ActualText` spans, on every
  platform the engine builds on. It is not a general PDF reader: a cross-reference
  stream, an encrypted file or another stream filter throws
  `PDFDocumentReader.ReadError.unsupported`. Nothing in rendering uses it, so output is
  unchanged.
- `PDFDocumentReader.Page.words` gives the text of a page as words (`PDFDocumentReader.Word`),
  each with the box its characters advance through by the widths the fonts declare in the
  file. Pieces of one word shown by several operators join; text drawn over other text
  stays a word of its own, so overlapping boxes can be found.
- `PDFDocumentReader` reads what a conformance check starts from: `version`, `producer`,
  `language`, `displaysDocumentTitle`, the XMP packet as `xmpMetadata` with the declared
  `pdfAConformance` and `pdfUAPart`, the `outputIntents` (`PDFDocumentReader.OutputIntent`)
  and the structure tree of a tagged document as `structure`
  (`PDFDocumentReader.StructureElement`: type, alternate text, marked content count and
  children). These report what the file declares; they do not prove conformance.
- `PDFDocumentReader.structureIssues(in:)` checks that a file this engine wrote is sound and
  returns what is wrong as `PDFDocumentReader.StructureIssue` values: every object the
  cross-reference table lists is where the table says, carries its number, parses and
  ends with `endobj`; every stream ends where its `/Length` says and decodes; every
  reference names an object the file holds; each page tree node counts its pages and each
  child names its parent; the trailer `/Size` covers every object; the file ends with
  `%%EOF`; and the whole document reads. Nothing in rendering uses any of this, so output
  is unchanged.
- `ResumeMarkdownTemplate.Options.fieldSyntax` (`.plainText`, the default, or `.markdown`)
  chooses how the text of a resume field is read. With `.markdown`, inline Markdown is
  kept, so a field can hold links, bold, italics and code. Either way a field stays one
  line and cannot start a heading, a list, a quote, a rule or a code fence. A title that
  already holds a link is not wrapped in the link of its `url` field. The default escapes
  every Markdown character as before.

### Fixed
- **Output change: the resume shows the email address.** The contact line of
  `ResumeMarkdownTemplate` linked the word `Email` to the address, so the address could
  not be read on paper. The link text is the address itself now, as literal text, still
  linked with `mailto:`.
- **Output change: lines fill the measure.** A line was broken early whenever its next
  word fit but the space after that word did not, so some lines ended one word short and
  the right edge was more ragged than the text called for. The space that ends a line
  takes no room now: a word moves down only when the word itself does not fit, and spaces
  alone never start a line. Paragraphs, headings, list items, block quotes, table cells,
  code blocks, footnotes, contents and index entries and diagram labels all wrap this
  way, so a document whose lines reach the measure can reflow, and its page count can
  drop. A line that did not reach the measure is drawn exactly as before.
- **Output change: aligned table cells.** A wrapped line in a centered or right aligned
  table cell was placed by a width that counted the space at its end, so it sat up to a
  space left of where it belonged. It is placed by its ink now. A diagram label that
  wraps is centered the same way.

## [0.13.0] - 2026-10-28

### Added
- `PDFOptions.lineHeightScale` multiplies the line height of every text element:
  paragraphs, lists, headings, block quotes, table cells, code blocks, footnotes and
  display math. The default is `1`, so existing output is unchanged byte for byte. A
  larger value loosens the lines, for a document meant to be read and marked up, and a
  smaller one tightens them. The renderer clamps the value to `0.5...3` and uses the
  default for a value that is not finite.

## [0.12.0] - 2026-10-08

### Added
- `PDFOptions.outlineMaxHeadingLevel` sets the deepest heading level that gets an entry
  in the PDF outline. The default is `6`, so existing output is unchanged. A smaller
  value keeps deeper headings out of the outline while they stay valid destinations
  for internal links. A deck that draws its own text as headings can end its outline at
  the slide.
- `PDFOptions.headingDestinationsAtPageTop` makes a heading's destination the top of
  its page instead of the heading itself. The default is `false`, so existing output is
  unchanged. A deck, where each page is one slide, sets it so that following an outline
  entry, or the entry a viewer highlights for the page on screen, matches the page.

## [0.11.0] - 2026-10-05

### Added
- Index term variants. A string in `PDFOptions.Index.terms` may list forms
  separated by pipes, `flattening|flatten|flattens|flattened`: the first form is the
  heading, every form is matched as a whole word or phrase (case and diacritic
  insensitive, never inside code), and a page holding several forms is listed once
  under the heading. Forms are trimmed, repeated forms collapse, `\|` is a literal
  pipe, and the same form under two headings records under both. An empty form
  (`a||b`, a leading or trailing pipe) throws the new
  `MarkdownPDFError.indexTermEmptyForm(term:)`; a blank term is still ignored.
  `PDFOptions.Index.Term` (`heading`, `variants`, `init(parsing:)`, `forms`, `text`)
  parses and prints the text form. Terms without a pipe, and inline markers, behave
  exactly as before, so existing documents render byte for byte the same.

## [0.10.0] - 2026-10-05

### Added
- `PDFOptions.colophon` (`PDFOptions.Colophon`, `.disabled` / `.enabled` /
  `.enabled(markdown:assetsBaseURL:)`) adds a colophon as the final page or pages,
  after the index (which is otherwise always last). The default text is a
  `Colophon` heading, a `*Title* by Author.` line (a missing part is dropped), a
  sentence about MarkdownPDF, and the open-source link with visible text and a real
  URI annotation to `https://codeberg.org/MarkdownPdfHQ/MarkdownPDF`. Custom
  Markdown replaces the default entirely; empty custom text throws the new
  `MarkdownPDFError.colophonTextEmpty`. The colophon shares the table of contents
  and index convergence loop, reaches the outline and the contents with its page
  number, carries page numbers, and is not searched by the index. Documents
  without it render byte-for-byte as before.
- `PDFOptions.ignoreHTMLComments` (`PDFOptions.IgnoreHTMLComments`, `.disabled` /
  `.enabled`) and `MarkdownParser.Options.ignoreHTMLComments` delete HTML comments
  before parsing, block and inline, including multi-line ones, so markers such as
  `<!--print-only-->` and `<!--say: ...-->` do not print. Comments in fenced code
  and inline code stay literal, `<!-- pagebreak -->` is kept, an unterminated
  `<!--` stays visible text, and a line left empty by a deletion disappears. Off
  by default, which is byte-identical.
- `PDFOptions.cover` (`PDFOptions.Cover`) makes a full-page cover physical page 1,
  before the table of contents. The picture is a PNG or JPEG given as
  `.data(Data)` or `.file(path, relativeTo: URL?)` (`PDFOptions.Cover.ImageSource`),
  decoded exactly like a body image, so an RGBA PNG composites over white through
  its soft mask. It is scaled by `min(W / w, H / h)` and centred, up as well as down;
  aspect ratios within 0.1% of the page's fill it exactly, otherwise the bars show
  the page background (white by default). The cover carries no page number: the page
  after it is printed page 1 (or `firstPageNumber`), `Page N of M` and
  `skipsFirstPage` start there, the table of contents and index print those printed
  numbers, and links, destinations and the outline address physical pages. It is the
  first outline item ("Cover"), is not a table of contents entry, and is a Figure
  with alt text built from the title and author when the document is tagged. A
  missing or undecodable image throws the new
  `MarkdownPDFError.coverImageUnreadable` or `.coverImageUnsupported`. Documents
  without a cover render byte-for-byte as before.
- `PDFOptions.author` writes `/Author` to the Info dictionary and `dc:creator` to the
  XMP packet, next to the title. Blank values write nothing.
- PNG images with transparency and the remaining PNG formats now embed instead of
  falling back to the `[Image: alt]` placeholder: RGBA and gray plus alpha (8 and
  16 bit), palette images including `tRNS`, gray and RGB colour keys, 1 to 16 bit
  depths, and Adam7 interlace. Colour and alpha are written as an image XObject and
  a `/SMask` soft mask; a fully opaque alpha channel emits no mask. 8 bit gray and
  RGB PNGs without `tRNS` keep their byte-identical pass-through encoding. The
  portable inflater now decodes dynamic Huffman blocks, and a new `PNGDecoder`
  unfilters all five scanline filters and verifies chunk CRCs.

- `PDFOptions.pageNumbers` (`PDFOptions.PageNumbers`) draws page number footers:
  bottom center, outside (alternating by printed parity) or right; plain,
  `Page 1 of N`, or lowercase Roman; a custom first page number; optionally no
  footer on the first page. Text uses the document's regular font role, is an
  artifact when tagged, and stays inside the bottom margin. The table of contents and
  index print the same labels. A bottom margin under twice the footer size throws
  `MarkdownPDFError.pageNumbersNeedBottomMargin`.
- `PDFOptions.index` (`PDFOptions.Index`) appends a back-of-book index from
  `{{index: term}}` / `{{index: main > sub}}` markers and a term list matched as
  whole words. Sorted with a platform-independent case and diacritic fold, grouped
  under letter headings, with linked page references and ranges such as `12-14`. The
  heading reaches the outline and table of contents. New public API:
  `MarkdownInline.indexMarker(term:)` (a new case on a public enum, produced only
  with `MarkdownParser.Options.indexMarkers`).
- `MarkdownPDFRenderer.render(sources:startsEachSourceOnNewPage:)` and
  `MarkdownSource` render several Markdown sources as one PDF: per-source image
  folders, per-source footnote labels, collision-free heading destinations, and a
  page break between sources. `render(markdown:assetsBaseURL:)` is unchanged.
- The table of contents and index share one convergence loop. Decoded images are
  cached across its passes.

### Changed
- The fixed Huffman encoder updates its match buckets in place, six times faster on
  flat images. Compressed output is byte identical.

### Fixed
- Space after a fenced code block now matches the space before it. The cursor sits
  on the next line's baseline, so the old 8 pt drop left the next block's first
  line touching the box's bottom edge. The drop now adds the ascender plus the
  visible gap above the box. Output changes only for documents with fenced code
  blocks; documents without them are byte-identical.

## [0.9.0] - 2026-10-04

### Added
- `PDFOptions.imageMaxHeightFraction` sets how tall a standalone image may be drawn,
  as a fraction of the page height. The default stays `0.45`, so existing output is
  unchanged. Slide-sized pages can raise it so a picture fills the slide.

## [0.8.0] - 2026-07-10

### Added
- Bundled DejaVu Sans regular, bold, and oblique faces plus DejaVu Sans Mono as
  licensed Swift package resources. `PDFOptions.EmbeddedFonts.dejaVu` selects
  them explicitly. By default, parsed documents containing a scalar outside
  WinAnsi now select all four roles and embed only used glyphs, while WinAnsi-only
  documents retain compact PDF base fonts. Bundle lookup is cached and degrades
  to the base-font path when an installation omits package resources. Runs that
  reach a missing glyph retain authored extraction through `/ActualText`.
  Reduced font programs carry deterministic six-letter PDF subset tags.

## [0.7.0] - 2026-07-10

### Added
- Vertical (tategaki) Japanese and Chinese text. A fenced ` ```vertical ` (or ` ```tategaki `)
  block now sets its text top to bottom in a right-hand column, columns advancing right to
  left and flowing onto further pages when one fills; a source line break starts a new
  column. A new vertical shaper applies the font's `vert` feature so brackets and the
  ideographic comma and full stop take their vertical forms while ideographs stand upright,
  and reads vertical advances from `vmtx`; the shaped glyph ids and advances match CoreText's
  vertical typesetter exactly. Each glyph is drawn upright at its own baseline, so the run
  stays recoverable in reading order through `/ToUnicode` (a reading-order extractor recovers
  it; a geometry-only extractor re-sorts a multi-column block), and the block is PDF/UA-1 and
  PDF/A-2a conformant. A font without vertical metrics falls back to a code block rather than
  rendering the text as tofu. Latin runs are set upright (not rotated) for now.
- CID-keyed CFF (CJK) font subsetting. A CJK OpenType font's `CFF ` program runs to
  ten-plus megabytes; it was embedded whole for every document, so a one-line Chinese or
  Japanese PDF carried the entire font. It is now subset to the glyphs the document draws:
  the used charstrings are desubroutinized (subroutine calls inlined) so the subset needs no
  subroutine INDEXes and no renumbering, glyph ids are compacted, and the charset, FDSelect,
  and Private DICTs are rebuilt while each glyph keeps its CID so PDF addressing is unchanged.
  A Hiragino CJK page dropped from an eleven-megabyte font embed to a three-kilobyte subset,
  verified against fontTools to draw outlines identical to the originals across the whole
  font, and still validates PDF/A-2a and PDF/UA-1. A font the subsetter cannot rewrite
  (name-keyed, or one with an explicit FontMatrix) falls back to the whole program.
- Hebrew shaping: composition and niqqud positioning. Pointed Hebrew now composes its
  presentation forms (shin dot, sin dot, letter+dagesh) and places the vowel points on
  their letters, instead of drawing the marks at nominal positions. A new Hebrew shaper
  reorders the letter-modifying marks (dagesh, shin/sin dot) next to their consonant,
  composes them with GSUB `ccmp` (reusing the shared GSUB applier the Arabic path uses),
  and attaches the remaining niqqud with the `hebr`-script GPOS mark lookups (reusing the
  shared mark positioner); a pointed run is shaped whole and drawn right-to-left with
  `/ToUnicode` preserved, while an unpointed run stays on the ordinary path unchanged.
  Verified against `hb-shape`: every one of 999 letter-and-mark combinations (each
  consonant with each niqqud, and each vowel stacked with meteg or dagesh) matches glyph
  and offset exactly. A composed base+mark glyph drawn right-to-left in visual order would
  make a text extractor place the point before its letter (the composed glyph's
  multi-scalar `/ToUnicode` is reversed with the run); such a run now carries an
  `/ActualText` override so `pdftotext` and `mutool` recover the letter before its point.
  The override text is stored in visual (reversed) order on purpose: every extractor that
  honors `/ActualText` re-applies bidi to the replacement text, so logical order would
  extract fully reversed. Two caveats follow from this. A reader that consumes
  `/ActualText` verbatim without re-ordering (a strictly spec-conforming consumer, and
  possibly assistive technology) would read a composed run reversed; this trades a
  guaranteed-wrong extraction in the common tools for a possible-wrong extraction in a
  strict one. And `mutool`/PyMuPDF, which do not re-bidi a lone base+mark pair, place the
  mark before the letter for a single composed cluster on its own (e.g. a bare בּ), and
  occasionally add a duplicated word or a mid-word space around a composed cluster; both
  words remain present and searchable after Unicode normalization
  ([#53](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/53)).
- GPOS type-8 chained-context positioning for Hebrew niqqud and cantillation. The mark
  positioner now runs the `mark` feature's chained-context (type 8) lookups after base
  attachment, matching each on the glyphs before, at, and after a position and applying the
  nested lookup it selects: a type-1 single adjustment (holam after a bare consonant is
  nudged 25 units, so holam haser matches the reference instead of sitting 25 units off), a
  type-4 re-anchor (a vowel and meteg under one letter split apart instead of stacking at
  one anchor), or a type-2 pair adjustment (both value records applied). At each position
  the subtables are tried in order and only the first match applies before the cursor
  advances past the input, so a font that lists two subtables covering one spot does not
  double the adjustment. The reader gained single (type 1), pair (type 2), and
  chained-context (format 3 subtable) parsing with a value-record decoder driven by the
  value-format bitmask. A font whose mark feature has no type-8 lookup (Noto Naskh Arabic
  has none) finds nothing to run, so Arabic positioning is byte-identical (verified: the
  same document rendered before and after has an identical hash). Verified against
  `hb-shape` over a 5116-combination sweep in canonical mark order (every consonant with
  every niqqud, each vowel with meteg or dagesh, and each vowel with a cantillation accent,
  singly and stacked) at zero divergences
  ([#53](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/53)).
- Canonical (combining-class) ordering of Hebrew marks before shaping. Niqqud or
  cantillation marks typed out of order (for example meteg before its vowel) are now
  stably reordered by canonical combining class before composition, the way the reference
  shaper normalizes a mark run, so the same text places its marks identically regardless of
  the order the marks were typed. Every Hebrew combining mark is reordered by raw canonical
  combining class (unlike Arabic, which follows UTR #53 for some marks): the reference's
  order was confirmed to equal stable canonical order as `shape(run) == shape(canonical(run))`
  over every permutation of a broad mark set, and the engine then verified against `hb-shape`
  over 244 permuted-order combinations at zero divergences. Already-canonical input is
  unchanged, so the earlier sweeps still hold
  ([#53](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/53)).
- Composition is abandoned for an invalid Hebrew cluster, matching the reference. A shin
  dot or sin dot on a base other than shin does not occur in Hebrew; the reference shaper
  responds by leaving every mark in that cluster separate rather than composing any of
  them, including a dagesh that would otherwise compose with its letter. The `ccmp`
  composition now skips such a cluster, so its marks stay separate. A run with no invalid
  cluster, which is every well-formed Hebrew run, still composes in one pass exactly as
  before. Verified against `hb-shape`: the invalid dagesh-plus-dot combinations on
  non-shin bases now match, while shin with dagesh and shin dot still composes to its
  presentation glyph ([#53](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/53)).
- Canonical ordering of the core Arabic harakat before shaping. When the short vowels,
  tanwin, shadda, or sukun (U+064B..U+0652) are typed out of order (e.g. shadda before a
  vowel), they are reordered by combining class before shaping so they stack the way the
  reference shaper stacks them. A generated table carries the combining class for every
  non-zero-class scalar (Unicode 17.0.0); the ordering is a stable per-mark-run sort that
  never crosses a starter and performs no decomposition. Only runs made up entirely of the
  core harakat are reordered: HarfBuzz orders other marks (hamza, the Quranic annotation
  marks, subscript alef) by UTR #53 rather than raw combining class, so a run containing
  one is left in typed order to match the reference exactly. Extraction recovers the
  reordered (canonically-equivalent) mark order. Verified against `hb-shape` over an
  816-case sweep (harakat, modifier, and Quranic marks in both orders on several bases):
  24 placements fixed, zero regressions versus the prior behavior
  ([#48](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/48)).
- Arabic `ccmp` mark composition and GSUB `IgnoreMarks`. Two refinements that bring
  vocalized Arabic closer to the reference shaper. The contextual matcher now honors the
  `IgnoreMarks` lookup flag, skipping harakat when matching, so a vocalized lam-alef
  (لَا) gets the same contextual refinement as the unvocalized form. And the `ccmp`
  feature is now applied, so a font that provides one glyph for a mark combination (e.g.
  shadda + vowel) composes it instead of drawing two marks; the composed glyph is then
  placed by GPOS. Verified against `hb-shape` across a 253-word sweep (every harakat on
  23 base letters, plus shadda + vowel combinations) with zero divergences, and مُحَمَّد
  (which previously diverged) now composes and positions correctly. Input that needs
  canonical combining-class reordering first still diverges and is a tracked follow-up
  ([#48](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/48)).
- Arabic GPOS mark positioning: combining marks now sit precisely on their letters.
  Before, harakat (Arabic vowel marks) and niqqud were drawn at the pen with no
  attachment, so vocalized text was legible but not typographically placed. A new GPOS
  reader parses the `mark` (mark-to-base) and `mkmk` (mark-to-mark) format-1 lookups
  into anchor tables; the shaper attaches each mark to its base (and stacks a mark on a
  preceding mark) at the offset `targetAnchor - markAnchor`, and the render path draws
  each positioned glyph with a text-line move off the baseline. A run with no mark
  offsets is still shown in a single operator, byte-identical to before. Verified
  against `hb-shape`: the shaped offsets match glyph for glyph across vocalized words
  (single harakat, a six-mark word, and a genuine two-superscript-alef stack exercising
  `mkmk`), and vocalized Arabic renders with marks on their bases while `/ToUnicode`
  still recovers the vowels. One caveat: because a positioned run shows each glyph in
  its own operator, Poppler's `pdftotext` inserts spurious spaces inside it (its word
  segmentation keys off the per-glyph moves); extractors that honor `/ToUnicode` (mutool,
  Preview, Acrobat) recover the text intact
  ([#48](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/48)).
- Arabic contextual (GSUB type 5/6) lam-alef refinement. Before, lam-alef collapsed to
  the canonical single presentation ligature (uniFEFB/uniFEFC); a font like Noto Naskh
  refines it with a coverage-based contextual `rlig` lookup into its own two-glyph pair.
  The shaper now runs the `rlig` feature's lookups in LookupList order (the type-5
  contextual refinement, then the type-4 ligature) over the shaped buffer, so lam-alef
  (لا لأ لإ لآ) and words like سلام match `hb-shape` glyph for glyph, both in the shaping
  core and end to end through the renderer, with each output glyph keeping its own source
  scalar for `/ToUnicode`. A new GDEF glyph-class reader and shared OpenType ClassDef
  reader back the contextual matcher. Scope: coverage-based (format 3) lookups with
  nested single substitutions; mark skipping (IgnoreMarks) and contextual formats 1/2
  (glyph- and class-based, including `ccmp` mark composition) are deferred, so a
  contextual match across an interposed mark is conservatively missed rather than
  mis-made ([#48](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/48)).
- Arabic (cursive) shaping core: the joining algorithm plus GSUB positional forms.
  Before, Arabic rendered in disconnected isolated letters. The shaper resolves each
  letter's positional form (isolated/initial/medial/final) from the Unicode joining
  algorithm (authoritative `DerivedJoiningType` data for every cursive script), then
  applies the font's `isol`/`init`/`medi`/`fina` single substitutions and `rlig`
  ligatures (lam-alef) through a new general GSUB reader (lookup types 1 and 4,
  script `arab`). The glyph ids match HarfBuzz exactly within that scope, verified by
  a differential test against `hb-shape`. Contextual shaping (GSUB type 5/6, e.g.
  Noto's stylistic lam-alef) and GPOS mark positioning are deferred, as is wiring the
  shaper into the render path with RTL ordering; today this is the
  independently-tested shaping core
  ([#42](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/42)).
- Embedding a face from a TrueType/OpenType Collection (`.ttc`/`.otc`). A collection
  was rejected outright, which blocked embedding the system fonts that cover CJK,
  Arabic, and Hebrew (they ship as collections). The parser now reads the `ttcf`
  header and follows the selected face's directory offset; because table records
  carry absolute file offsets, glyph mapping and subsetting are unchanged.
  `PDFOptions.EmbeddedFontSource` gains a `faceIndex` (default 0) to pick the face,
  and an out-of-range index reports a typed error. Algorithm grounded in the
  reference-engine corpus (reportlab, openpdf, libharu, hexapdf)
  ([#41](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/41)).
- Embedding OpenType fonts with PostScript (CFF, Adobe Type 2) outlines (`OTTO`),
  which most CJK system fonts use instead of `glyf`. Such a font was rejected outright;
  it now embeds and renders. A new `CFF ` table reader parses the header, Name and Top
  DICT INDEXes, the CharStrings INDEX (glyph count), and the charset, and detects
  CID-keyed fonts from the `ROS` operator, exposing each glyph id's CID. A CID-keyed
  CFF (the CJK shape) is embedded whole as a `CIDFontType0` descendant font with a
  `CIDFontType0C` `FontFile3`, and the content stream addresses each glyph by the CID
  its charset assigns, which the viewer maps back through the embedded CFF's own
  charset (so there is no `CIDToGIDMap`). A name-keyed (non-CID) CFF embeds as a
  `CIDFontType0` with an `OpenType` `FontFile3`: a single-face source is embedded whole,
  and a face inside a collection is first reconstructed into a standalone single-face
  sfnt. It is never emitted as a bare `Type1C` program, which under a `CIDFontType0`
  descendant is a composite/simple mismatch that fails PDF/A and PDF/UA validation.
  Widths (`/W`) and `/ToUnicode` are emitted as on the `glyf` path. Every CFF read is
  bounds-checked and malformed input throws a typed error rather than trapping. Verified
  end to end against a system CJK font and a system name-keyed CFF: `qpdf --check` and
  `mutool clean` pass, `pdftotext` recovers the characters, a Poppler-vs-MuPDF raster
  witness confirms real glyphs with correct widths, and veraPDF reports the
  collection-face path compliant with PDF/A-2a and PDF/UA-1. Whole-font only for now:
  charstring subsetting (to shrink the embedded program) and de-duplicating an identical
  font program shared across roles (a heading and body role currently embed one copy
  each) are tracked optimizations. The `glyf` embedding path is byte-for-byte unchanged.
  Grounded in the Adobe CFF and Type 2 Charstring specs and PDF 32000-1 §9.7.4
  ([#49](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/49)).

### Fixed
- Embedding a font with non-spec table checksums no longer fails. Apple system
  fonts routinely ship incorrect `head`/table checksums, so strict validation
  rejected them (`invalidTableChecksum`) even though they are structurally valid
  and the embedder subsets and rebuilds the font anyway. Table-checksum validation
  is now opt-in (`parse(validateChecksums:)`, default off, matching reference
  engines); the structural bounds checks and per-table parsers still reject
  genuinely corrupt fonts. Combined with the collection support, real macOS system
  fonts (e.g. Apple Symbols, and the Armenian Mshtakan collection) now embed
  ([#43](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/43)).
- Heading anchor slugs are stable across Unicode normalization forms, so an
  internal link resolves whether the heading or the link was authored precomposed
  or decomposed. The slug generator kept the ASCII base of a decomposed accent
  (`e` + U+0301 → `cafe`) but dropped a precomposed one wholesale (`é` → nothing),
  so `# Café` slugged to `caf-du-monde` or `cafe-du-monde` depending on the source
  bytes. It now decomposes and drops the combining marks, folding an accented
  letter to its ASCII base for both forms (`café` → `cafe`, `naïve` → `naive`,
  `čokolada` → `cokolada`), with an explicit fold for the Latin letters that carry
  no canonical decomposition (`đ` → `d`, `ø` → `o`, `ł` → `l`, `æ` → `ae`,
  `ß` → `ss`), and applies the same folding to link targets. Because folding maps
  more headings onto the same base, generated destination names are now checked for
  uniqueness against the names already issued rather than a per-base counter, so a
  later heading whose slug equals an earlier disambiguation (`Cafe 2` after
  `Café`/`Cafe`) no longer emits a duplicate `/Dests` key. Note that folding two
  visually distinct headings (`Café` and `Cafe`) to the same base makes a bare
  `#cafe` link resolve to the first; the second is reachable only via its
  disambiguated `#cafe-2`
  ([#39](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/39)).
- Decomposed (NFD) diacritics no longer render their combining mark as `?` on the
  base-14 path. `WinAnsiEncoding` has the precomposed accented letters but no
  combining marks, so a sequence like `e` + U+0301 (the form macOS and many web
  sources produce) drew the base letter and then `?`. NFC normalization now folds
  the sequence to the single precomposed WinAnsi byte at the two base-14
  chokepoints: `PDFSyntax.LiteralString.serialized` for every emitted WinAnsi text
  string (page content and `/ActualText`, and also the outline and Info `/Title`,
  named destinations, and tagged `Alt`, which bypass the run path) and
  `PDFTextEncoding.portableScalars` for the matching measured width. So the glyphs,
  the width, the copied text, and the bookmarks all agree, and the NFD forms of
  `š`, `ž`, `à`, `ü`, and the like now render too. The embedded path reads
  `run.text` directly and is unaffected, so its shaper keeps attaching marks.
  Characters with no WinAnsi form even when precomposed (Croatian `č`, `ć`, `đ`)
  still need an embedded font; a decomposed one now folds to that single
  unrepresentable scalar and prints one `?` (matching the precomposed form) instead
  of leaving the base letter visible
  ([#37](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/37)).
- A font that resolves a real character to glyph 0 (`.notdef`) no longer slips a
  `.notdef` reference into content. In `cmap` format 4 the `idRangeOffset == 0`
  branch returned `code + idDelta` without a zero check (and the glyph-array branch
  checked only the pre-`idDelta` value), and format 12 returned a group's computed
  id without checking for 0; separately, a GSUB ligature substitution whose output
  glyph is 0 was applied instead of dropped. Either way a character mapped to
  `.notdef` made `covers(_:font:)` report it covered while it rendered `.notdef`,
  and under a conformance profile shipped a document referencing `.notdef` in
  content while claiming PDF/UA-1 or PDF/A-2a. Both format-4 branches and the
  format-12 path now report a resolved glyph 0 as absent, and a ligature rule whose
  output is `.notdef` is dropped so the cluster renders un-ligated, so the
  missing-glyph policy and the coverage probe handle every route correctly
  ([#35](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/35)).
- A visible scalar the embedded font's cmap lacks (an emoji, a CJK glyph the
  subset omits, a stray combining mark) no longer aborts the whole document. The
  glyph mapper's default `.reject` policy threw `missingGlyph` and dropped every
  page; in a plain PDF the render path now maps that one scalar to the font's
  `.notdef` glyph while the strict `.reject` probe stays in `covers(_:font:)` so
  math-symbol transliteration is unchanged. Because every `.notdef` occurrence
  shares PDF character code 0, distinct missing scalars would collide in the
  `/ToUnicode` CMap, so a `.notdef` glyph contributes no mapping (the unrenderable
  scalar drops from text extraction while the rest of the page is preserved), and
  a font resource that draws nothing but `.notdef` omits `/ToUnicode` entirely
  rather than trapping on the empty-CMap precondition. Under a PDF/UA-1 or
  PDF/A-2a profile the fallback is disabled and a missing glyph still refuses,
  because those profiles forbid referencing `.notdef` in content, so the notdef
  fallback would ship spec-violating output under a conformance claim
  ([#33](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/33)).
- Invisible default-ignorable format controls no longer abort an embedded-font
  render or paint `?` on the base-14 path. A zero-width space, joiner, non-joiner,
  word joiner, soft hyphen, variation selector, Hangul filler, or tag character
  whose glyph the embedded font's cmap omits made `TrueTypeGlyphMapper` throw
  `missingGlyph` and drop the whole document. Per Unicode these render invisibly,
  so they are stripped from page-text runs before either font path measures or
  encodes them, generalizing the BOM strip from #27. The strip is deliberately
  narrow: the explicit bidi controls stay with `BidiParagraphOrdering` (which
  refuses text it cannot order rather than reorder it wrongly), and the
  line/paragraph and interlinear-annotation separators stay in place because
  deleting them would fuse the words or annotations they delimit. The
  outline/document `/Title` encoding is a separate path and still substitutes `?`
  there ([#29](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/29),
  [#33](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/33)).
- Base-14 advance widths now match the Adobe Core-14 AFM metrics for the whole
  WinAnsi set. Any non-ASCII WinAnsi scalar that was neither hand-listed nor
  ASCII-decomposable (Æ, ß, ½, Ø, the superscripts, the ordinals) measured at the
  width of ? (556), so a line of them overran the page and, on the embedded path,
  wrote wrong values into /Widths and overlapped. The tables are generated from the
  AFM files through the WinAnsi encoding vector, per face (bold differs from
  regular at 31 code points), and the ASCII quote and grave advances are corrected
  to their true metrics ([#30](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/30)).
- A chart or pie slice value large enough to overflow the geometry no longer
  crashes the renderer. `2 * pi * value` overflowed to Inf and `Inf / total` gave
  NaN, which trapped in `Int(NaN)` (arc segment count) and `Int(value.rounded())`
  (legend formatter). A finiteness guard at PDF number serialization also stops any non-finite coordinate
  from reaching the content stream as an unparseable nan/inf token ([#22](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/23)).
- Deeply nested lists and block quotes no longer explode the page count. Each list
  level added 24pt and each quote 14pt of indent unclamped; past the page width the content column went negative and every
  token landed on its own near-empty page, so a few KB of markdown produced
  hundreds of pages. The indent is capped so a usable column always remains
  ([#24](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/25)). Shallow lists
  are unchanged.

- A link or image whose destination ends in a stray `"` (`[a](")`,
  `[site](https://example.com")`) no longer crashes the renderer. The trailing
  quote was mistaken for a title close, building an inverted string range. A title
  is now taken only from a distinct opening quote before the closing one; otherwise
  the quote belongs to the destination
  ([#19](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/19)).

### Fixed

- A block quote's left rule now takes its origin from the first drawing inside the
  quote, not from the cursor when the quote opened. A first block that broke the
  page before drawing (a heading, a code fence, a figure, a table) left a rule on a
  page carrying no quote content
  ([#13](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/13)).
- Quoting a block no longer destroys its indentation. `stripBlockQuoteMarker` trimmed
  the content after the `>`, dedenting the whole quote to column zero, so a nested
  list, an indented code block, or a continuation line could not survive being
  quoted ([#17](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/17)). The
  marker is now up to three spaces, a `>`, and at most one space.
- A list marker inside a themed block quote now takes the quote's color, while
  keeping its own font face, so italicising a quote no longer leaves black bullets
  beside quote-colored text
  ([#12](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/12)). This covers
  bullets, ordered numbers, and task checkboxes, whose box and check stroke are
  drawn from the same `.listMarker` color. The built-in themes give `.blockQuote`
  and `.listMarker` the same `bodyColor`, so their output is unchanged.

### Added

- Block quotes honor `backgroundColor` from their `.blockQuote` theme role. The
  fill is inserted just above the page background rather than appended, because a
  quote's height is unknown until its blocks have rendered and its text is already
  in the content stream by then
  ([#10](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/10)). Nested quotes
  stack, page-spanning quotes get one fill per page, and the fill is a tagged
  artifact so PDF/UA-1 still passes.

- Nested lists. `parseUnorderedList` and `parseOrderedList` now take indentation
  seriously: a marker indented to the previous item's content column belongs to
  that item, and the item's lines are re-parsed as a document of their own. That
  brings nested lists at every depth, continuation lines indented to the content
  column, and block content inside items such as extra paragraphs and code fences
  ([#3](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/3)). Container
  nesting is bounded at `BlockParser.maximumNestingDepth`; beyond it an item's
  content is kept as prose rather than recursed into.
- A blank line between two siblings now yields one loose list instead of two
  lists, so an ordered list no longer restarts its numbering after a blank line.
- `MarkdownBlock.pageBreak`, written as `<!-- pagebreak -->`, starts a new page.
  An HTML comment keeps the directive invisible in other Markdown renderers.
  Trailing breaks are dropped by the parser and leading or consecutive breaks
  collapse in the renderer, so a break can never emit a blank page. Any other
  HTML comment keeps its existing visible-text rendering.
- Block quotes honor their `.blockQuote` theme role: `fontRole` and `color` style
  the quoted prose, and `borderColor` strokes a left rule down every page the
  quote occupies. Previously only the spacing multipliers had any effect
  ([#4](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/4)). No built-in
  theme sets `borderColor`, so default output is unchanged. `backgroundColor`
  remains unhonored for quotes
  ([#10](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/10)).

### Fixed
- A byte-order mark (U+FEFF) in text no longer aborts the render. The embedded-font
  path classified it as an Arabic presentation form and threw
  `unsupportedComplexScriptScalar`; the base-14 path drew it as `?`. It is invisible
  formatting and is stripped, at the scalar level, from drawn page text on both
  paths (document metadata such as outline titles is a separate encoding path)
  ([#27](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/27)).

- A run of unmatched inline openers (`[[[…`, `![![…`, `<<<…`, `[a]([a](…`) no longer
  parses in O(n^2) time. Each failed opener scanned to the end of the source while
  the loop advanced one character, so a few KB of one byte wedged the parser for
  seconds. A memo of "this close character is absent from here on" makes it linear;
  a 40 KB run now parses in milliseconds. Output is unchanged.
- A link or image whose destination ends in a stray `"` (`[a](")`,
  `[site](https://example.com")`) no longer crashes the renderer. The trailing
  quote was mistaken for a title close, building an inverted string range. A title
  is now taken only from a distinct opening quote before the closing one; otherwise
  the quote belongs to the destination
  ([#19](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/19)).

- A block quote's left rule now takes its origin from the first drawing inside the
  quote, not from the cursor when the quote opened. A first block that broke the
  page before drawing (a heading, a code fence, a figure, a table) left a rule on a
  page carrying no quote content
  ([#13](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/13)).
- Quoting a block no longer destroys its indentation. `stripBlockQuoteMarker` trimmed
  the content after the `>`, dedenting the whole quote to column zero, so a nested
  list, an indented code block, or a continuation line could not survive being
  quoted ([#17](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/17)). The
  marker is now up to three spaces, a `>`, and at most one space.
- A list marker inside a themed block quote now takes the quote's color, while
  keeping its own font face, so italicising a quote no longer leaves black bullets
  beside quote-colored text
  ([#12](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/12)). This covers
  bullets, ordered numbers, and task checkboxes, whose box and check stroke are
  drawn from the same `.listMarker` color. The built-in themes give `.blockQuote`
  and `.listMarker` the same `bodyColor`, so their output is unchanged.

- Unordered list items now draw a bullet through the `.listMarker` theme role.
  Previously only ordered items and task checkboxes drew a marker, so bullet
  lists rendered as bare indented lines ([#2](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/2)).
- The marker is chosen per bound font: U+2022 where the font can draw it, an
  ASCII hyphen as fallback, and no marker at all when an embedded font can draw
  neither. A base-14 marker is also omitted under `PDFOptions.Conformance`,
  where an unembedded base-14 font would otherwise fail `validateConformance`
  and reject a document that rendered before.
- `renderList` now reserves the height of a list item's first block rather than
  a single text line, so an item whose body is a standalone image no longer
  strands its marker at the bottom of the previous page.
- Mermaid diagrams, native charts, and standalone images now separate themselves
  from the following block with the theme's paragraph spacing on top of the 12pt
  below the figure, which a following line's ascender consumed
  ([#7](https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/7)). The trailing
  gap is applied to the cursor, not reserved, so a figure that fits on the page
  still fits.

## [0.6.0] - 2026-06-26

### Added

- Flowcharts that are wider than the page content area are now uniformly scaled
  down (smaller font and boxes) until they fit, instead of falling back to source.
  A wide left-to-right chain of nodes renders as a shrunk diagram rather than a
  code block. Diagrams that already fit are unchanged.

## [0.5.0] - 2026-06-25

### Added

- Native charts now truncate an over-wide series or category label with an
  ellipsis instead of failing the whole chart, so descriptive labels render in
  the PDF rather than dropping to visible source.
- Mermaid flowcharts now render dashed edges (`-.->`, both plain and labeled)
  as dashed lines.
- Mermaid flowcharts now lay out cyclic graphs by breaking back-edges, so a
  flowchart with a cycle renders instead of falling back to source.

### Changed

- License changed from MIT to AGPL-3.0. MarkdownPDF is now dual licensed:
  AGPL-3.0 for open-source use, with a commercial license available for
  closed-source or otherwise AGPL-incompatible use (see `COMMERCIAL.md`).
  Versions published before this change remain available under their original
  MIT terms.

## [0.4.2] - 2026-06-07

### Fixed

- Precomposed Unicode subscript and superscript characters (for example `x₁`,
  `H₂O`, `xᵢ`, `n²`) no longer abort `render(markdown:)` when the embedded font
  lacks those glyphs. TeX math fonts such as Latin Modern Math do not ship
  precomposed sub/superscript glyphs, so the renderer now folds those codepoints
  to their base character and renders the base glyph instead of throwing
  `missingGlyph`. Genuinely unmappable characters still reject. Fixes #221.

### Fixed

- A standalone image whose target cannot be resolved or decoded (a missing file,
  a site-absolute `/assets/...` path with no asset root, or an unsupported format
  such as SVG) no longer throws from `render(markdown:)` and fails the whole
  document. It now degrades to a visible `[Image: alt]` placeholder, the same way
  a remote image does, and the document still renders. Fixes #211.

## [0.4.0] - 2026-06-03

### Changed

- Render the full WinAnsi (Windows-1252) character set in the default base-14
  profile, with no embedded font. Accented Latin (`é`, `ñ`, `ü`, `ç`, ...), the
  CP1252 punctuation block (curly quotes, en/em dashes, NBSP, bullet), and
  common symbols (`€`, `£`, `¢`, `©`, `®`, `™`, `°`, `±`) now paint as their real
  glyphs instead of `?`. Previously only printable ASCII (`0x20-0x7E`) rendered
  and everything else was replaced with a question mark. Content-stream literal
  strings now emit high bytes as octal escapes, the font `/Widths` cover the full
  `32-255` range with AFM-derived advances, and the page `/ActualText` carries
  the original text. Characters beyond WinAnsi (CJK, complex scripts, color
  emoji) still fall back pending epic #210. First phase of #210.

## [0.3.0] - 2026-06-03

### Changed

- Restructure the repository as a pure, git-resolvable SwiftPM package, mirroring
  the MathTypeset layout: `Package.swift` at the repo root, `Sources/`, and
  `Tests/`. A consumer can now depend on it with
  `.package(url: ".../MarkdownPDF.git")`. One package, multiple `MarkdownPDF*`
  targets: the `MarkdownPDF` library, the `MarkdownPDFLinux` and `MarkdownPDFMac`
  renderer entry points, `MarkdownPDFResume`, and the engine documentation, with
  the full `MarkdownPDFTests` and `MarkdownPDFResumeTests` suites kept in the
  package (they `@testable`-import the engine, so they cannot live in a consumer).

### Removed

- The `markdownpdf` / `resumepdf` command-line executables and the `Apps/` and
  `Main.xcworkspace` developer shell move to the separate `MarkdownPDFCli` repo,
  which consumes this package plus MathTypeset. The engine repo is now library-only.

## [0.2.0] - 2026-06-03

### Added

- Draw math symbols (operators, relations, Greek, arrows: `\sum` -> ∑, `\pm` ->
  ±, `\sigma` -> σ, and so on) with their real Unicode glyphs when the active
  embedded font covers them, falling back to the ASCII transliteration per
  symbol only where the font has a gap. Previously every symbol used the ASCII
  transliteration. The portable base-14 profile still renders all-ASCII (it
  covers no math glyphs), so its output is unchanged; an embedded math-capable
  font now matches a web/SVG render of the same source. Consumes the
  `MathTypeset` 0.5.0 `unicodeWhereCovered` symbol style, with the embedded
  font's `cmap` answering coverage.
- Parse TeX horizontal spacing commands in math (`\quad`, `\qquad`, `\,`, `\:`,
  `\;`, `\!`, and `\ `) through MathTypeset 0.6.0. Previously any of these forced
  the whole formula to fall back to visible source; the math-handbook showcase
  rows that use `\qquad` now typeset.
- README gallery of real rendered PDF pages, a four-panel hero banner
  (multilingual text, native charts, a Mermaid diagram, and mathematics), and a
  dedicated Mathematics showcase cell drawn from the scientific-article fixture.

### Changed

- Tolerate a zero-height MuPDF line in the character-quad witness the same way
  the per-glyph check already does (#197): a line made only of legitimately tiny
  nested sub/superscript glyphs (`a_{i,j}^{n+1}`, `2^{2^{x}}`) can report a
  zero-height quad. Only a clearly negative (flipped) line height is a defect;
  zero or negative width still fails.
- Retire the completed child issues from the in-progress roadmap diagrams
  (Current Hardening and Math typesetting), keeping each diagram focused on the
  work that remains. Every epic stays visible as a node in the Epics overview.

## [0.1.0] - 2026-06-03

### Added

- Initial Pure Swift Markdown parser, PDF renderer, and `markdownpdf` CLI.
- Direct PDF serialization with Apple font names and no embedded fonts.
- Parser and renderer tests for tables, images, inline styles, and PDF structure.
- `MarkdownPDFLinux` and `MarkdownPDFMac` renderer entry products.
- MuPDF character-quad and cross-renderer raster validation for generated PDFs.
- Deterministic PDF metadata, named heading destinations, outline objects, and
  internal heading links.
- Portable Mermaid flowchart rendering for a documented Swift-only subset, with
  visible fallback for unsupported Mermaid syntax.
- Portable embedded-font and ToUnicode implementation plan for future Type 0
  and CIDFontType2 work.
- Internal Type 0, CIDFontType2, FontFile2, and ToUnicode object models for the
  portable embedded-font profile.
- Pure Swift TrueType metadata parser with table bounds, checksums, cmap
  discovery, horizontal metrics, names, and OS/2 embedding policy gates.
- Internal TrueType glyph mapping and width measurement for the portable
  embedded-font profile.
- Deterministic ToUnicode CMap generation with range compression, chunking, and
  glyph-mapping conflict detection.
- Opt-in CID text writing, TrueType subsetting, CIDToGIDMap streams, and public
  `PDFOptions.EmbeddedFonts` role mapping for caller-provided TrueType data.
- CI-safe embedded-font fixtures using generated Swift TrueType data and an
  installed DejaVu Sans smoke-test path instead of committed font binaries.
- Opt-in portable syntax coloring for supported fenced code block language
  hints, with extraction, geometry, and raster witnesses.
- Opt-in TeX-math parsing for inline `$...$`, display `$$...$$`, and fixed
  `\(...\)` and `\[...\]` delimiters, including nested forms, laid out by a Pure
  Swift box-and-glue subset with visible source fallback for unsupported
  commands.
- `PDFOptions.MathTypesetting.fontBacked` profile that requires an embedded
  OpenType `MATH` font for the styled math role and uses its constants for
  display-math layout.
- Diverse multilingual showcase corpus combining prose, TeX math, native charts,
  Mermaid diagrams, and mixed-script tables, including a large multi-chapter
  handbook, rendered with embedded fonts under the full visual witness battery
  and across popular page formats (US Letter, Legal, Tabloid, A3, A5).

### Fixed

- Scale embedded-font CID `/W` widths and FontDescriptor metrics (FontBBox,
  Ascent, Descent, CapHeight) from the font `unitsPerEm` space to PDF 1000-unit
  glyph space. Fonts with `unitsPerEm != 1000` (DejaVu and Liberation use 2048)
  previously rendered garbled in viewers: glyphs spread apart, adjacent words
  overlapped, and lines collided vertically, because viewers advance glyphs from
  `/W` and derive glyph heights from the descriptor.
- Run the full visual witness battery (Poppler `pdftotext -tsv` word-box
  geometry, MuPDF character quads, and a Poppler-vs-MuPDF raster comparison) on
  embedded-font fixtures so width and metric scaling regressions fail the build
  instead of passing extraction-only checks.
- Stop the MuPDF character-quad witness from flagging legitimately tiny math
  sub/superscripts (zero-height, positive-width slivers) as non-positive size;
  only a clearly negative (flipped) height is now a defect.

### Changed

- Consume the shared `MathTypeset` package (0.4.0) for the TeX-math engine
  (parser, layout, metrics, OpenType MATH reader) instead of in-tree copies. The
  renderer bridges the package's neutral `MathRun`/`MathColor` output to PDF text
  and rules through a thin adapter; the math witness corpus is unchanged. The
  engine is now shared with the Tiledown project.
- Draw the `\sqrt` radical sign as scaling vector strokes that grow with the
  radicand, instead of the literal word `sqrt`. Math symbols keep their ASCII
  transliteration in the portable profile, since the base-14 and open CI fonts
  do not cover the Unicode math block.
- Move the full study-only source snapshot corpus (33 third-party projects) out
  of `researchcode/` into the private companion repository `MarkdownPDFResearch`,
  keeping only a small high-signal subset (`pydyf`, `unicode-linebreak`,
  `unicode-bidi`, `libdeflate`, `zlib`) locally. This shrinks the public
  repository and keeps it classified as Swift.
- Model PDF object registration, xref tables, trailers, and file envelopes as
  typed Swift structures.
- Model the PDF catalog, flat page tree, and page dictionaries as typed Swift
  structures.
- Track page resource usage and resource dictionaries through typed Swift
  structures.
- Model image XObjects and reusable image resource references through typed
  Swift structures.
- Build page content streams from typed PDF operator structures.
- Measure table column widths from header and body content, preserve alignment,
  and repeat table headers across page breaks.
- Validate Mermaid edge-label placement during planning and fall back visibly
  when labels would collide with diagram nodes.
