# MarkdownPDF

**Follow updates on [@diyamantina](https://x.com/diyamantina).**

[![Style and namespacing](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/style.yml/badge.svg)](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/style.yml)
[![Swift macOS](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/swift-macos.yml/badge.svg)](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/swift-macos.yml)
[![Swift Linux](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/swift-linux.yml/badge.svg)](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/swift-linux.yml)
[![Swift WASM](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/swift-wasm.yml/badge.svg)](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/actions/workflows/swift-wasm.yml)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)

MarkdownPDF is a Pure Swift Markdown to PDF renderer. It parses Markdown, lays
the document out, and serializes PDF bytes directly in Swift.

The core renderer is written to build on macOS, Linux, Windows, and WebAssembly
(wasm32-unknown-wasip1). What was checked for 0.20.0: the full test suite ran on
macOS; the engine built for WebAssembly and rendered test pages under wasmkit; the
engine library compiled for Linux (static SDK, x86_64) and no test ran on Linux;
Windows was not built. It does not use PDFKit,
CoreGraphics, WebKit, wkhtmltopdf, Chromium, LaTeX, browser renderers,
JavaScript, Python, shell renderers, or C Markdown/PDF libraries.

> **Text coverage and help wanted.** ASCII and the full WinAnsi (Western
> European) set render with no embedded font. Content outside WinAnsi selects
> bundled DejaVu automatically, covering Central European Latin, Cyrillic,
> Greek, technical symbols, and more. Colour emoji are drawn with the bundled
> Twemoji. Full Unicode is in progress and **contributions are very welcome**:
> CJK glyph coverage and font fallback for every script. See
> [Help Wanted: International Text](#help-wanted-international-text).

<p align="center">
  <img src="Docs/images/hero.png" alt="Example pages rendered by MarkdownPDF: multilingual text, native charts, and a mixed-content handbook" width="100%">
</p>

## Gallery

Real PDF pages produced by MarkdownPDF, rendered here as images. Output is
deterministic: two runs on macOS with the same Markdown and options wrote
identical files (Linux has not been compared), and embedded fonts travel inside
the file so every viewer draws the same glyphs. Each document is read back and checked by the package's own reader.

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="Docs/images/multilingual.png" alt="Multilingual prose rendered to PDF" width="100%"><br>
      <sub><b>Multilingual text</b>: diacritic Latin, Cyrillic, and Greek with embedded TrueType fonts and correct width scaling.</sub>
    </td>
    <td width="50%" valign="top">
      <img src="Docs/images/charts.png" alt="Native vector bar chart" width="100%"><br>
      <sub><b>Native vector charts</b>: bar, line, and pie drawn with PDF path operators, not rasterized images.</sub>
    </td>
  </tr>
  <tr>
    <td valign="top">
      <img src="Docs/images/diagram.png" alt="Mermaid flowchart rendered to PDF" width="100%"><br>
      <sub><b>Diagrams</b>: a portable Mermaid flowchart subset, including dashed edges and cyclic graphs, drawn with native PDF shapes and text, beside a table and a task list.</sub>
    </td>
    <td valign="top">
      <img src="Docs/images/code.png" alt="Code blocks and tables" width="100%"><br>
      <sub><b>Code and specs</b>: fenced code blocks across languages, tables, and a portable Mermaid subset.</sub>
    </td>
  </tr>
  <tr>
    <td valign="top">
      <img src="Docs/images/tables.png" alt="Mixed-script tables" width="100%"><br>
      <sub><b>Mixed-script tables</b>: alignment, column measurement, wrapping, and empty cells across scripts.</sub>
    </td>
    <td valign="top">
      <img src="Docs/images/math.png" alt="Display mathematics rendered to PDF" width="100%"><br>
      <sub><b>Mathematics</b>: display equations laid out by a box-and-glue engine, with nested fractions, sub/superscripts, and scaling stroke radicals.</sub>
    </td>
  </tr>
</table>

## What Works Today

MarkdownPDF is early, but it already emits inspectable PDF 1.4 files with
deterministic object order, xref offsets, trailer data, page resources, metadata,
heading destinations, outlines, link annotations, text, and image XObjects.

The generic renderer currently covers:

- Headings, paragraphs, block quotes, thematic breaks, and raw HTML as visible
  text.
- Emphasis, strong text, strike-through, inline code, links, and backslash
  escapes. In a tagged PDF a link is a `Link` structure element; a link that wraps
  over lines is one element with one annotation.
- A flow graph from a `tile flow` fenced block (`edge: a -> b` lines), running to
  the right, or from top to bottom with `direction: down`.
- Ordered lists, unordered lists, fenced code blocks, and GFM tables.
- Local JPEG and PNG images resolved relative to the input document. PNG support
  covers every colour type and bit depth, Adam7 interlace, and transparency
  (alpha channels, palette `tRNS`, colour keys), written as an image XObject with a
  soft mask. A PNG that cannot be decoded falls back to the `[Image: alt]`
  placeholder.
- PDF document title metadata, heading outlines, and internal heading links.
- Opt-in generated table of contents with final page numbers and internal links.
- Opt-in full-page cover (`MarkdownPDF.Render.Options.cover`) as physical page 1 from a PNG or JPEG
  (RGBA PNG composited over white), fitted and centred on the page and left
  unnumbered; the page after it is printed page 1. It is the first outline item and a
  Figure with alt text when tagged. `MarkdownPDF.Render.Options.sourceURL`, `subject` and `keywords` add the address the document came from, its subject and its keywords to the metadata. `MarkdownPDF.Render.Options.author` adds the author to the PDF
  metadata.
- Opt-in colophon (`MarkdownPDF.Render.Options.colophon`) as the last page after the index, with a
  default text or custom Markdown, and opt-in removal of HTML comments
  (`MarkdownPDF.Render.Options.ignoreHTMLComments`) so authoring markers do not print.
- Opt-in page number footers (`MarkdownPDF.Render.Options.pageNumbers`): bottom center, outside, or
  right; plain, `Page 1 of N`, or lowercase Roman; custom first number; skip the
  first page. Drawn in the document's font set and marked as an artifact when
  tagged.
- Opt-in back-of-book index (`MarkdownPDF.Render.Options.index`) built from `{{index: term}}` and
  `{{index: main > sub}}` markers and an optional term list matched as whole words
  (a term may list variant forms under one heading, `flattening|flatten|flattened`),
  sorted by a platform-independent fold, grouped by letter, with linked page
  references and ranges such as `12-14`. It lands in the outline and the table of
  contents.
- Merging several Markdown sources into one PDF with
  `MarkdownPDF.Render.Engine.render(sources:)`: per-source image folders, footnotes scoped
  per source, collision-free heading destinations, and a page break between sources.
- Standard PDF base fonts for WinAnsi-only documents, without embedding a font
  program.
- Automatic bundled DejaVu for parsed content outside WinAnsi, plus explicit
  selection through `MarkdownPDF.Render.Options.EmbeddedFonts.dejaVu`.
- Custom embedded TrueType font data through `MarkdownPDF.Render.Options.EmbeddedFonts`, using
  Type 0 / CIDFontType2 fonts, ToUnicode maps, and subsetted FontFile2 streams.
- Source code in colour for 38 languages, on by default for a fenced block that
  names its language.
- Configurable `MarkdownPDF.Render.Options.Theme` styling with built-in default, dark, and print
  themes plus a code-syntax color surface.
- Opt-in TeX-style math parsing through `MarkdownPDF.Render.Options.MathTypesetting`, with a
  Pure Swift subset for inline math, display math, scripts, fractions, scaling
  stroke radicals, fixed delimiters, horizontal spacing (`\quad`, `\qquad`, and
  the thin/medium/thick/negative spaces), extraction text, and visible fallback
  for unsupported commands. Symbols draw with their real Unicode glyphs (∑, ±,
  σ, ...) when the active embedded font covers them, falling back to an ASCII
  transliteration per symbol where it does not. The math engine lives in the
  shared, dependency-free [MathTypeset](https://codeberg.org/MarkdownPdfHQ/MathTypeset)
  package. `MarkdownPDF.Render.Options.MathTypesetting.fontBacked` additionally requires the
  styled math role to use an embedded OpenType font with a `MATH` table.
- Opt-in Pure Swift `/FlateDecode` compression for page content streams and
  embedded FontFile2 streams when the encoded bytes are smaller than raw bytes.
- Opt-in tagged PDF structure output with `/MarkInfo`, `/StructTreeRoot`,
  `/ParentTree`, page `/StructParents`, and marked-content IDs.
- Opt-in PDF/UA-1 and PDF/A-2a conformance profiles through
  `MarkdownPDF.Render.Options.Conformance.pdfUA1`, `.pdfA2A`, and `.pdfUA1AndPDFA2A`. The
  tests check what the profiles require of the file (identifiers, output
  intent, embedded fonts, structure tree, title, language); a full conformance
  run is not verified, see [Docs/NOT-VERIFIED.md](Docs/NOT-VERIFIED.md).

The compatibility target is CommonMark plus GFM tables and
images. The generated PDF profile is intentionally small, typed, and documented
under `Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/`.

## Not Yet Supported

The default profile renders ASCII and the full WinAnsi (Western European) set
with no embedded font. If parsed content contains a scalar outside WinAnsi, the
whole document switches coherently to subsetted bundled DejaVu roles. Custom
fonts remain available through `MarkdownPDF.Render.Options.EmbeddedFonts` for scripts DejaVu
does not cover.

Not yet handled: base-14 `Symbol`/`ZapfDingbats` pictograph routing, bundled CJK
glyph coverage, and full per-run coverage-driven font fallback. See
[Help Wanted: International Text](#help-wanted-international-text). The guiding
principle throughout: render every character the active fonts can represent, and
degrade visibly and recoverably, never with a silent `?`.

Quotes and lists nest to 16 levels. A deeper one is drawn as ordinary paragraphs with its markers as typed, so no
word is lost. The Markdown parser has its own limit of 32 levels, past which the text is already plain.

## Package Products

| Product | Kind | Purpose |
|---|---|---|
| `MarkdownPDF` | Library | Portable layout engine and direct PDF byte writer; reads Markdown with the ExtendedMarkdown package. |
| `MarkdownPDFLinux` | Library | Linux-facing entry point for the portable renderer. |
| `MarkdownPDFMac` | Library | macOS-only entry point. It currently delegates to the portable renderer. |
| `MarkdownPDFCode` | Library | Source code cut into words of one kind each, for a page or a PDF. Uses nothing of the other products. |
| `MarkdownPDFResume` | Library | Structured resume JSON to Markdown template. |

This package ships libraries only. The `markdownpdf` and `resumepdf`
command-line tools live in the separate
[MarkdownPDFCli](https://codeberg.org/MarkdownPdfHQ/MarkdownPDFCli) repository, which
depends on these libraries.

`MarkdownPDFMac` is available only when the package is built on macOS. iOS
support is not claimed.

## Install

The package follows its own dependencies by branch, so take it by branch too:

```swift
.package(url: "https://codeberg.org/MarkdownPDFHQ/MarkdownPDF.git", branch: "main"),
```

and add `.product(name: "MarkdownPDF", package: "MarkdownPDF")` to your target.

## Quick Start

Use the portable renderer directly:

```swift
import Foundation
import MarkdownPDF

let markdown = "# Hello\n\nA small PDF renderer."
let data = try MarkdownPDF.Render.Engine().render(markdown: markdown)
try data.write(to: URL(fileURLWithPath: "hello.pdf"))
```

Use custom page settings:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(
    pageSize: .letter,
    margins: MarkdownPDF.Render.Options.Margins(top: 48, right: 48, bottom: 48, left: 48),
    baseFontSize: 11,
    fontSet: .pdfBase,
    title: "Example",
)

let markdown = "# Letter Page\n\nCustom page settings."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Loosen the line spacing. The scale multiplies the line height of every text element,
and the default of `1` keeps the theme's own spacing:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(lineHeightScale: 1.5)
let markdown = "# Agreement\n\nTerms that are easy to read and mark up."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Keep list items and sections from breaking across pages. Each one moves to the next
page whole when it does not fit in what is left of the current page. The default keeps
nothing together, which leaves existing output unchanged:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(keepTogether: [.listItems, .sections])
let markdown = "## Experience\n\n- Built the capture pipeline.\n- Led the audit.\n"
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Read a rendered PDF back, to check it from Swift without another program: page count
and sizes, the text of each page, the title and author, the outline and the links.
The reader reads the files this engine writes and refuses anything else:

```swift
import MarkdownPDF

let data = try MarkdownPDF.Render.Engine().render(markdown: "# Title\n\nSee [the site](https://example.com).")
let document = try MarkdownPDF.Inspect.Reader(data: data)
let lines = document.pages[0].lines          // ["Title", "See the site."]
let headings = document.outline.map(\.title) // ["Title"]
let targets = document.links.map(\.target)   // [.uri("https://example.com"), ...]
```

Keep a title, an author or a heading outside Western European intact in the PDF
metadata and the outline. The default writes these strings as WinAnsi and replaces
what it cannot hold, which leaves existing output unchanged:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(title: "Životopis", author: "Mihaela Mihaljević", documentStrings: .unicode)
let markdown = "# Mihaela Mihaljević\n\nSenior iOS Architect."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Generate a visible table of contents:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(tableOfContents: .enabled)
let markdown = "# Report\n\n## Methods\n\nBody."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Number the pages (`1`, `Page 1 of N`, or Roman), and append an index built from
inline markers and a term list:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(
    tableOfContents: .enabled,
    pageNumbers: MarkdownPDF.Render.Options.PageNumbers(isEnabled: true, format: .ofTotal),
    index: MarkdownPDF.Render.Options.Index(isEnabled: true, terms: ["layer", "animation|animations|animated"]),
)
// `animation|animations|animated` is one heading, "animation", listing the pages of
// any of its forms once; write `\|` for a literal pipe.
// `{{index: term}}` and `{{index: main > sub}}` in the Markdown add entries.
let markdown = "# Book\n\nA layer tree. {{index: tree > layer}}"
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Put a full-page cover in front of the document. The cover is physical page 1, has no
page number, and the first page after it is printed page 1:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(
    title: "The Book",
    tableOfContents: .enabled,
    pageNumbers: MarkdownPDF.Render.Options.PageNumbers(isEnabled: true, format: .ofTotal),
    author: "A. Writer",
    cover: .enabled(image: .file("cover.png", relativeTo: assetsFolder)), // or .data(bytes)
)
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: "# Chapter\n\nText.")
```

End the book with a colophon after the index, and keep authoring comments such as
`<!--print-only-->` out of the page:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(
    title: "The Book",
    index: MarkdownPDF.Render.Options.Index(isEnabled: true, terms: ["layer"]),
    author: "A. Writer",
    ignoreHTMLComments: .enabled, // drops `<!--...-->`, keeps code and `<!-- pagebreak -->`
    colophon: .enabled, // or .enabled(markdown: "# Credits\n\nSet in Fira Sans.")
)
```

The words the library adds ("Footnotes", "Page 1 of 3", what a reader hears for a ticked box) follow the language of the document.
English and Croatian are built in, and any other language gets the English words. Give your own for the rest:

```swift
import MarkdownPDF

var words = MarkdownPDF.Render.Options.Words.english
words.footnotes = "Fußnoten"
words.pageOfTotal = "Seite {page} von {total}"
let options = MarkdownPDF.Render.Options(
    taggedPDF: MarkdownPDF.Render.Options.Tagged(isEnabled: true, language: "de"),
    words: words, // leave it out and the language chooses
)
```

Render several Markdown files as one PDF, each resolving its own images:

```swift
import MarkdownPDF

let chapters = [
    MarkdownPDF.Input.Source(markdown: first, assetsBaseURL: firstFolder, name: "01.md"),
    MarkdownPDF.Input.Source(markdown: second, assetsBaseURL: secondFolder, name: "02.md"),
]
let data = try MarkdownPDF.Render.Engine(options: options).render(sources: chapters)
```

A picture you have in memory needs no file. Give its bytes by the address the text writes:

```swift
let page = MarkdownPDF.Input.Source(markdown: "![A gull](gull.png)", images: ["gull.png": bytes])
```

A fenced block that names a language is coloured. `CodeSyntaxHighlighting.languages`
lists the names; a block without one, or with an unknown one, stays plain. Keywords are
also heavier and comments slanted, for a page printed in grey. To draw code in one colour:

````swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(codeSyntaxHighlighting: .disabled)
let markdown = """
```swift
let answer = "portable"
```
"""
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
````

Enable tagged PDF structure output:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(
    title: "Accessible Draft",
    taggedPDF: .enabled,
)

let markdown = "# Tagged\n\nA PDF with a logical structure spine."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Enable the PDF/UA-1 profile:

```swift
import Foundation
import MarkdownPDF

let fontData = try Data(contentsOf: URL(fileURLWithPath: "OpenFont.ttf"))
let source = MarkdownPDF.Render.Options.EmbeddedFontSource(data: fontData)
let options = MarkdownPDF.Render.Options(
    embeddedFonts: .allRoles(source),
    title: "Accessible Draft",
    conformance: .pdfUA1,
)

let markdown = "# Tagged\n\nA PDF with embedded fonts and logical structure."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Enable the combined PDF/UA-1 and PDF/A-2a profile:

```swift
import Foundation
import MarkdownPDF

let fontData = try Data(contentsOf: URL(fileURLWithPath: "OpenFont.ttf"))
let source = MarkdownPDF.Render.Options.EmbeddedFontSource(data: fontData)
let options = MarkdownPDF.Render.Options(
    embeddedFonts: .allRoles(source),
    title: "Archival Draft",
    conformance: .pdfUA1AndPDFA2A,
)

let markdown = "# Archive\n\nA tagged PDF with embedded fonts and output intent."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Embed caller-provided TrueType font data:

```swift
import Foundation
import MarkdownPDF

let fontData = try Data(contentsOf: URL(fileURLWithPath: "OpenFont.ttf"))
let source = MarkdownPDF.Render.Options.EmbeddedFontSource(data: fontData)
let options = MarkdownPDF.Render.Options(
    embeddedFonts: .allRoles(source),
)

let markdown = "# Embedded\n\nThe font file is embedded as a subset."
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Force the four bundled DejaVu roles for any document:

```swift
import MarkdownPDF

let options = MarkdownPDF.Render.Options(embeddedFonts: .dejaVu)
let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
```

Without an explicit font choice, non-WinAnsi content selects bundled DejaVu and
WinAnsi-only content remains on base fonts. The caller is responsible for the
license of custom font data. The portable renderer rejects custom fonts whose
OS/2 embedding bits do not allow the subset profile. macOS font discovery is not
part of the shared core, and this does not claim iOS support.

Use the Linux-facing product:

```swift
import MarkdownPDFLinux

let markdown = "# Linux\n\nPortable PDF output."
let data = try MarkdownPDF.Linux.Renderer().render(markdown: markdown)
```

Use the macOS-facing product:

```swift
import MarkdownPDFMac

let markdown = "# macOS\n\nCurrently delegates to the portable renderer."
let data = try MarkdownPDF.Mac.Renderer().render(markdown: markdown)
```

The `markdownpdf` and `resumepdf` command-line tools live in the
[MarkdownPDFCli](https://codeberg.org/MarkdownPdfHQ/MarkdownPDFCli) repository, which
consumes this package.

See [Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/ResumeTemplate.md](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/ResumeTemplate.md) for the resume JSON
shape and journal inputs behind it.

## Validation

The test suite validates generated PDFs with code that lives in this package and
nothing else. No outside program is run to produce, read, measure, render or
convert a PDF or an image. There are three layers:

- `MarkdownPDF.Inspect.Reader`, the package's own reader, reads every rendered file back:
  pages and their sizes, the text of each page, title and author, outline,
  links, fonts, and the structure tree of a tagged document.
  `MarkdownPDF.Inspect.Reader.structureIssues(in:)` checks that the file is sound: every
  object the cross-reference table lists is where the table says and parses,
  every stream ends where its `/Length` says and decodes, every reference names
  an object the file holds, and the page tree counts its pages.
- The byte inspectors of the test target check object references, xref offsets,
  stream lengths, page resources, annotations, fonts, images, and canonical page
  structure on the raw bytes, with code that shares nothing with the reader.
- The reader is itself held to files typed out by hand in the tests, each with a
  known content or one deliberate fault, so it is not only checked against the
  writer that shares its author.

Layout-affecting renderer changes must keep the visual geometry tests passing.
Those tests render representative multi-page Markdown with dense prose, inline
styles, lists, tables, links, fenced code fallback, Mermaid diagrams, and page
breaks. They take the word boxes the reader builds from the position of each
text operator and the widths the fonts declare in the file, which is what a
viewer advances by. They fail on a word without a size, text outside page
bounds, same-line word overlap, and words of different lines that collide.

What the package cannot check yet is listed in
[Docs/NOT-VERIFIED.md](Docs/NOT-VERIFIED.md): anything that needs pixels (the
package has no rasterizer) and full PDF/A and PDF/UA conformance runs (the
package has no validator for those profiles). The tests for those properties are
kept, disabled with a reason that names that file, and fail if enabled.

Set `MARKDOWNPDF_ARTIFACT_DIR` while running tests to preserve witness outputs.
The visual layout tests write the representative PDF, the extracted text, and
the word boxes as tab separated lines under that directory, with a `README.txt`
manifest naming each witness. The macOS and Linux workflows, when they run, upload
those files as `markdownpdf-witness-linux` and `markdownpdf-witness-macos`.

Embedded-font tests use generated Swift TrueType fixtures for deterministic
coverage, the bundled DejaVu faces for default-selection tests, and installed
open fonts for an external smoke test. The external witness path is passed
through `MARKDOWNPDF_OPEN_FONT_PATH`.

See [Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/PDFValidationTooling.md](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/PDFValidationTooling.md)
and [Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/PDFVisualLayoutValidation.md](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/PDFVisualLayoutValidation.md)
for the earlier research into outside validation programs. Both notes are
superseded: the project no longer runs those programs, and the notes are kept as
prior art. See
[Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Rules/PDFWitnessGate.md](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Rules/PDFWitnessGate.md) for the policy
future PDF features must satisfy.

## Build and Test

```sh
swift build
swift test
```

The pre-push hook (`git config core.hooksPath .githooks`) runs the style checks,
the build and the tests on the machine that pushes; a release also needs
`scripts/check-heavy.sh`. On the host only the style workflow has run since
2026-11-25: the Swift workflows for macOS, Linux and WebAssembly last ran then and
failed.

WebAssembly is checked by building the engine as a dependency of a small package
and running the result under wasmkit. It needs the Swift toolchain and the
WebAssembly SDK of the same version:

```sh
export SWIFT=/path/to/toolchain/usr/bin/swift WASM_SDK=swift-6.3.3-RELEASE_wasm
export SCRATCH=/path/for/build/products WASMKIT=/path/to/toolchain/usr/bin/wasmkit
bash scripts/check-wasm32.sh --build
bash scripts/check-wasm32.sh --run
```

Link your own WebAssembly program with a larger stack than the default 64 KiB, or
nested lists and quotes trap: `-Xlinker -z -Xlinker stack-size=4194304`.

Useful local checks from the repository root:

```sh
./scripts/check-style.sh
swiftformat . --config .swiftformat --lint
swiftlint --config .swiftlint.yml
```

## Documentation

All project documentation lives in a Swift-DocC catalog at
`Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/`, the single source of truth for architecture, conventions, the research
record, and the coding rules. Build it locally:

```sh
swift package --allow-writing-to-directory ./docs-archive \
  generate-documentation --target MarkdownPDFDocumentation
```

Entry points into the catalog:

- [Design](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Design.md): implementation architecture and constraints.
- [Conventions](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Conventions.md): project conventions.
- [Resume template](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/ResumeTemplate.md): resume JSON and template behavior.
- [Research overview](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/ResearchOverview.md): map of the research record behind each feature.
- [Coding rules](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Rules/RulesOverview.md): the conventions contributors and tooling follow.
- [CONTRIBUTING.md](CONTRIBUTING.md): contributor setup, branches, commits, and pull requests.
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md): community standards and enforcement.

The catalog landing page groups every article under Topics.

## Platform Boundaries

- Portable behavior means macOS and Linux for the full package, plus Windows and
  WebAssembly (WASI) for the core engine. The tests read their fixtures and
  discover fonts through POSIX paths, so Windows and WASI are targets to build,
  not full test runs.
- `MarkdownPDFMac` is a macOS target hook, not a separate backend yet. It is
  compiled into the package only on a macOS host.
- iOS support is not implemented or tested.
- The default portable text profile keeps WinAnsi content on base fonts. A
  parsed scalar outside WinAnsi selects subsetted bundled DejaVu roles. If
  DejaVu lacks a glyph, its visible missing-glyph signal is used and
  `/ActualText` preserves the authored run for extraction.
- Issue #95 completed the
  hard fixture corpus pass with duplicate headings, generated ToC pressure,
  internal and external links, nested quotes, lists, wide tables, reused local
  images, remote image fallback, raw HTML fallback, code blocks, Mermaid drawing,
  and unsupported Mermaid fallback.
- Issue #97, landed by
  PR [#98](https://codeberg.org/MarkdownPdfHQ/MarkdownPDF/pull/98), completed the A4
  and external manuscript witness pass. It adds sustained manuscript prose, A4
  page-size assertions, tables, local and remote figures, supported Mermaid
  drawing, unsupported Mermaid fallback, a complete patent fixture, Formidabble
  source-style manuscript coverage, an App Intents framework manuscript, an
  optimized WWDC transcript witness path, a full WWDC source bundle for explicit
  large-fixture stress runs, and an all-page raster comparison for the A4
  manuscript. That raster comparison ran on outside rasterizers and is no longer
  verified, see [Docs/NOT-VERIFIED.md](Docs/NOT-VERIFIED.md).
- The full WWDC fixture is committed for special stress coverage. Run it with
  `MARKDOWNPDF_LARGE_FIXTURE_TESTS=1 swift test --filter FixtureTests/wwdcLargeFixtureRendersSelectedOversizedAssetsWhenEnabled`
  from the repo root.
- Issue #99 completed
  source-code formatting research and implementation, including the reported
  quote-stroke, crammed-layout, glyph-overlap, and image-presence regressions.
  Issue #120 landed the
  portable syntax-coloring implementation. Issue
  #122 landed Unicode
  combining diacritics and CJK / kanji coverage. Issue
  #135 landed
  screenshot-reported source-code layout regression coverage across code,
  quotes, headings, images, and fallback text. Issue
  #123 landed RTL
  manuscript hardening. Issue
  #141 landed the #135
  negative-control proof. Issue
  #146 preserved staged
  research for the next implementation shortlist. Issue
  #142 landed the
  line-break correctness follow-up for Thai, Khmer, Japanese non-starters, and
  Hangul. Issue
  #143 expanded
  syntax-coloring coverage with data-driven comment delimiters for shell,
  YAML, XML/HTML, Pascal, Lisp-family, SQL, Lua, Haskell, Ada, Erlang, LaTeX,
  and Visual Basic hints.
- Issue #100 added named
  PDF page sizes through `MarkdownPDF.Render.Options.PageSize`: the A-series A0 through A6 plus
  `letter`, `legal`, and `tabloid`.
- Apple system font names remain available through
  `MarkdownPDF.Render.Options.FontSet.appleSystem`. They are names only and are never embedded.
- Research source snapshots, when present, are evidence only. They are not
  package dependencies. See
  [Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/SourceSnapshotPolicy.md](Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/SourceSnapshotPolicy.md).

## Design Constraints

- Pure Swift source.
- Direct PDF byte generation.
- No runtime shell-out to another renderer or validator during rendering.
- No PDFKit, CoreGraphics, WebKit, browser renderers, LaTeX, JavaScript, Python,
  shell renderers, or C Markdown/PDF libraries in implementation.
- The bundled fonts are DejaVu, Latin Modern Math and Twemoji, each with its license (see
  [Bundled fonts and credits](#bundled-fonts-and-credits)).
- Standard PDF base fonts for WinAnsi-only documents, with content-driven
  subsetted DejaVu for text outside WinAnsi.
- Apple system font names remain available through
  `MarkdownPDF.Render.Options.FontSet.appleSystem` and are never embedded.
- Linux generation support through Foundation and byte-level PDF serialization.
- Small, testable public API.

## Roadmap Legend

The first Mermaid diagram is the shared legend for roadmap status colors.

```mermaid
flowchart TD
    L0["Done"]:::done
    L1["Active"]:::active
    L2["Review"]:::review
    L3["Next"]:::next
    L4["Todo"]:::todo

    L0 --> L1 --> L2 --> L3 --> L4

    classDef done fill:#e8f5e9,stroke:#2e7d32,color:#111;
    classDef active fill:#e3f2fd,stroke:#1565c0,color:#111;
    classDef review fill:#f3e5f5,stroke:#7b1fa2,color:#111;
    classDef next fill:#fff8e1,stroke:#f9a825,color:#111;
    classDef todo fill:#ececec,stroke:#9e9e9e,color:#111;
```

## Epics overview

Only the epics still in flight are shown, so the diagram stays focused on
remaining work. Completed epics are removed once their issue closes; the work
they delivered is recorded in the CHANGELOG and the Completed epics section
below. Update a node's color when an epic opens, starts, or closes.

```mermaid
flowchart TD
    E145["#145 Staged-research shortlist"]
    E131["#131 Math typesetting"]
    E210["#210 International text rendering"]
    E10["#10 macOS article-grade renderer"]

    E145 --> E131
    E210
    E10

    classDef done fill:#e8f5e9,stroke:#2e7d32,color:#111;
    classDef active fill:#e3f2fd,stroke:#1565c0,color:#111;
    classDef review fill:#f3e5f5,stroke:#7b1fa2,color:#111;
    classDef next fill:#fff8e1,stroke:#f9a825,color:#111;
    classDef todo fill:#ececec,stroke:#9e9e9e,color:#111;
    class E145,E131,E210 active;
    class E10 todo;
```

## Completed epics

These epics are fully landed and their child issues all closed, so their phase
diagrams have been retired to keep the roadmap focused on active work. The work
itself is described in the sections below and under `Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/`.

- #27: canonical PDF document structure.
- #48: portable article-grade fidelity hardening.
- #63: portable embedded-font foundation.
- #79: complex-script shaping and bidi.

## Current Hardening

Epic #145 gathered the
staged-research shortlist (charts, DEFLATE, tagged PDF, footnotes, theming,
fonts) plus the embedded-font and multilingual-showcase hardening that followed.
Those child issues have all landed, so they are retired from this diagram; only
the remaining work is shown. Update it after every child PR merge.

```mermaid
flowchart TD
    H4["#145<br/>Staged-research shortlist epic<br/>Active"]
    H10["#200<br/>Expand line height for tall inline math<br/>Next"]

    H4 --> H10

    classDef done fill:#e8f5e9,stroke:#2e7d32,color:#111;
    classDef active fill:#e3f2fd,stroke:#1565c0,color:#111;
    classDef review fill:#f3e5f5,stroke:#7b1fa2,color:#111;
    classDef next fill:#fff8e1,stroke:#f9a825,color:#111;
    classDef todo fill:#ececec,stroke:#9e9e9e,color:#111;
    class H4 active;
    class H10 next;
```

## Math typesetting roadmap

Epic #131 is the
standalone pure-Swift TeX-math subset. LaTeX is banned by the project boundary,
so inline `$...$` and display `$$...$$` are parsed, laid out by a box-and-glue
engine, and emitted as ordinary PDF text and rule drawing; unsupported
constructs render as visible source. The entry point, OpenType MATH table
reader, delimiter parsing, and the text linearization for extraction have landed and are
retired from this diagram; only the remaining work is shown. Update it after
every child PR merge.

```mermaid
flowchart TD
    M3["Scope 3+4<br/>Box-and-glue layout on font-backed metrics<br/>Active"]
    M4["Scope 2<br/>Symbol coverage: scripts, fractions, radicals, big ops, delimiters, Greek, relations, arrows, functions<br/>Active"]
    M6["Acceptance<br/>structure, text and word-box witnesses of the own reader<br/>Active"]

    M3 --> M4 --> M6

    classDef done fill:#e8f5e9,stroke:#2e7d32,color:#111;
    classDef active fill:#e3f2fd,stroke:#1565c0,color:#111;
    classDef review fill:#f3e5f5,stroke:#7b1fa2,color:#111;
    classDef next fill:#fff8e1,stroke:#f9a825,color:#111;
    classDef todo fill:#ececec,stroke:#9e9e9e,color:#111;
    class M3,M4,M6 active;
```

## macOS article-grade renderer roadmap

Epic #10 makes
`MarkdownPDFMac` the high-quality macOS product for scientific and technical
articles while keeping the portable core Linux-buildable. The mac product may
use Apple-native APIs such as CoreGraphics, CoreText, and ImageIO; the core
package and Linux product must not import Apple-only frameworks. No child issue
has started yet.

```mermaid
flowchart TD
    A0["#3 / #11<br/>Research macOS PDF stack and Quartz books<br/>Next"]
    A1["#9<br/>Scientific article fixtures and validation<br/>Todo"]
    A2["#4<br/>Embedded fonts and CoreText path<br/>Todo"]
    A3["#6<br/>Article-grade table layout<br/>Todo"]
    A4["#7<br/>Native chart and graph primitives<br/>Todo"]
    A5["#8<br/>Mermaid conversion for macOS<br/>Todo"]
    A6["#5<br/>Document table of contents<br/>Todo"]

    A0 --> A1 --> A2 --> A3 --> A4 --> A5 --> A6

    classDef done fill:#e8f5e9,stroke:#2e7d32,color:#111;
    classDef active fill:#e3f2fd,stroke:#1565c0,color:#111;
    classDef review fill:#f3e5f5,stroke:#7b1fa2,color:#111;
    classDef next fill:#fff8e1,stroke:#f9a825,color:#111;
    classDef todo fill:#ececec,stroke:#9e9e9e,color:#111;
    class A0 next;
    class A1,A2,A3,A4,A5,A6 todo;
```

## Help Wanted: International Text

MarkdownPDF renders Western European text with base fonts and automatically
selects bundled DejaVu for content outside WinAnsi. Any script a custom embedded
font covers also renders today. Reaching complete international coverage is a
focused body of work, and external contributions are very welcome. The design write-up
is in `Sources/MarkdownPDFDocumentation/MarkdownPDFDocumentation.docc/Research/InternationalTextRendering.md`.

What is shipped:

- **ASCII and WinAnsi (Western European)** in the default base-14 profile, with no
  embedded font: accented Latin, curly quotes, dashes, and common symbols.
- **Bundled DejaVu** is selected automatically outside WinAnsi and covers Central
  European Latin, Cyrillic, Greek, box drawing, arrows, stars, suits, checks, and
  super- and subscripts.
- **Custom embedded fonts** render any additional scripts they cover, including
  CJK.
- **Hebrew and Arabic** are ordered right to left, with Arabic joining and marks
  and pointed Hebrew, in a font that has the tables for it, as DejaVu does. Their lists, quotes and notes begin at
  the right. The columns of a table keep the order they are written in, the contents and the index stand at the left, and no reader of these languages has
  looked at the pages yet.
- **Colour emoji**, from the bundled Twemoji.

What is not there yet (help wanted):

- **Per-run coverage-driven font fallback**: route each grapheme to a covering
  font (including the base-14 `Symbol`/`ZapfDingbats` faces), fall back
  recoverably, never with a silent `?`. Includes variable-font instancing and
  TrueType Collection (`.ttc`) face selection.
- **Chinese and Japanese (CJK)** by default with an embedded font.
- **Further scripts**, such as Devanagari and Thai, which are refused today.

The constraint throughout: Pure Swift, Linux-buildable, no C libraries and no
CoreText in the core. See [CONTRIBUTING.md](CONTRIBUTING.md) to get started.

## License

MarkdownPDF is dual licensed as [AGPL-3.0](LICENSE) / commercial.

The AGPL is a free, open-source license, but that does not mean the software is
free of obligations. It is a copyleft license: any derivative work, including
software or a network service that incorporates MarkdownPDF, must also be
released under the AGPL-3.0 with its complete corresponding source. If you are
building something that cannot comply with the AGPL terms, a
[commercial license](COMMERCIAL.md) is available that exempts you from them.

See [COMMERCIAL.md](COMMERCIAL.md) for commercial licensing.

## Bundled fonts and credits

The package bundles three font sets, each with its exact upstream license beside it in `Sources/MarkdownPDF/Fonts`:

- DejaVu Sans, for text outside WinAnsi (`LICENSE-DejaVu.txt`).
- Latin Modern Math, for typeset formulas (`LICENSE-LatinModernMath-GUST.txt`, GUST Font License).
- Twemoji, for colour emoji (`LICENSE-Twemoji.txt`). Emoji graphics: Twemoji, Copyright 2020 Twitter, Inc and other contributors, used under
  CC BY 4.0; changes: converted to layered glyph outlines in a COLR font. The emoji graphics are Twemoji by Twitter, Inc. and other contributors and by the
  [continued Twemoji project](https://github.com/jdecked/twemoji), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); the
  font is the COLR/CPAL build of Twemoji 17.0.3 made by [twemoji-colr](https://github.com/breadgrocery/twemoji-colr) (release v17.0.3; that
  repository carries no licence file, so the licence of the art is the licence of the font as far as it is stated anywhere). The package reads the
  font's outlines and draws them as vector paths; no change is made to the artwork.
