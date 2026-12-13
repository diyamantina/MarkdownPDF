# Long documents: merge, cover, page numbers, index, and colophon

Render several Markdown files as one PDF, put a cover in front, number its pages,
and append a back-of-book index.

## Overview

These features cover the shape of a book: many source files, a cover, a table of
contents, page numbers in the footer, and an index at the end. Each is opt-in, and a document
that uses none of them renders byte-for-byte as before.

## Merging sources

``MarkdownPDF/Render/Engine/render(sources:startsEachSourceOnNewPage:)`` lays several
``MarkdownPDF/Input/Source`` values out as one document. Every source carries its own
``MarkdownPDF/Input/Source/assetsBaseURL``, so `![alt](../figures/a.png)` in two files names
two different images with no path rewriting.

- **Page breaks.** Each source after the first starts on a fresh page unless
  `startsEachSourceOnNewPage` is `false`. A source that would begin on an
  untouched page leaves no blank page.
- **Headings.** All headings share one destination namespace. A heading text that
  repeats across files gets the same `-2`, `-3` suffixes a repeated heading inside
  one file gets, so internal links and the outline stay unambiguous.
- **Footnotes.** Labels are scoped to their source: `[^1]` in two files are two
  footnotes. They are numbered consecutively in reference order and listed once,
  after the last source. A reference whose definition lives in another source stays
  literal text.
- **Title.** The PDF title is ``MarkdownPDF/Render/Options/title``.
- **One source.** `render(markdown:assetsBaseURL:)` is the one-source case of the
  same path, and its output is unchanged.

## Cover

``MarkdownPDF/Render/Options/Cover`` makes a full-page picture physical page 1, ahead of the table
of contents. The picture is a PNG or JPEG, supplied as
``MarkdownPDF/Render/Options/Cover/ImageSource/data(_:)`` (the bytes) or
``MarkdownPDF/Render/Options/Cover/ImageSource/file(_:relativeTo:)`` (a path resolved against a base
URL you pass in, or the working directory). Both are values; the renderer reads
nothing you did not hand it. It is decoded by the same code as body images, so an RGBA
PNG is composited over white through its soft mask.

**Fit rule.** The image is scaled by `min(pageWidth / imageWidth, pageHeight /
imageHeight)`, so the whole picture shows with its aspect ratio kept, and is centred.
It scales up as well as down, and the margins and ``MarkdownPDF/Render/Options/imageMaxHeightFraction``
do not apply. When the aspect ratios differ by at most 0.1%, as for an image cut to the
page's proportions (1 : 1.4142 on A4), the image is stretched by that imperceptible
amount to fill the page exactly, so no hairline of paper shows. Otherwise the bars
show the theme's page background, or white.

**Numbering.** The cover has no page number and no footer:

- The first page after the cover is printed page 1, or
  ``MarkdownPDF/Render/Options/PageNumbers/firstPageNumber``.
- `Page N of M` counts the pages after the cover. ``MarkdownPDF/Render/Options/PageNumbers/skipsFirstPage``
  refers to the first page after the cover.
- The table of contents and index print those printed numbers when page numbers are
  enabled, and physical numbers (the cover is page 1) when they are not.
- Links, named destinations and the outline address physical pages. The cover is the
  first outline item, titled "Cover", and is not a table of contents entry.

**Tagging.** With tagged PDF or a conformance profile, the cover is a Figure whose
alternate text is "Cover of Title by Author", leaving out whichever of the two is
missing. A missing or undecodable image throws
``MarkdownPDF/Render/Failure/coverImageUnreadable(_:)`` or
``MarkdownPDF/Render/Failure/coverImageUnsupported(_:)``; a cover is never dropped silently.

``MarkdownPDF/Render/Options/author`` is document metadata written beside the title: `/Author` in the
Info dictionary and `dc:creator` in the XMP packet.

``MarkdownPDF/Render/Options/sourceURL`` records where the document came from, so that a reader of the file finds
the address without parsing the pages: the custom Info key `/Source` and `dc:source` in the XMP
packet. ``MarkdownPDF/Render/Options/subject`` (`/Subject`, `dc:description`) and ``MarkdownPDF/Render/Options/keywords``
(`/Keywords`, `pdf:Keywords`) sit beside it. The text is kept exactly as given, with parentheses,
a backslash and any Unicode; only surrounding whitespace is trimmed, and an empty value writes
nothing. With none of the three set the output is byte for byte what it was before they existed.
The reader exposes them as `MarkdownPDF.Inspect.Reader.sourceURL`, `.subject` and `.keywords`. The key
`/Source` is not a key the PDF specification defines; a viewer that does not know it ignores it.

## Titles outside Western European

The title, the author, the outline entries and the alternate description of an image
are strings a reader shows in its own interface: the window title, the bookmark
sidebar, a screen reader. By default they are written as WinAnsi bytes, and a
character WinAnsi cannot hold, such as the `ć` of a Croatian name or any CJK
character, is replaced by an ASCII stand-in or by `?`. The page itself is not
affected: there the embedded fonts draw the real glyphs.

``MarkdownPDF/Render/Options/documentStrings`` set to ``MarkdownPDF/Render/Options/DocumentStrings/unicode`` keeps
every character. A string of ASCII only is written exactly as before, and any other
string is written as a UTF-16BE text string with a byte order mark. The default is
``MarkdownPDF/Render/Options/DocumentStrings/winAnsi``, which leaves existing output unchanged byte
for byte. The XMP packet is UTF-8 in both modes.

## Page numbers

``MarkdownPDF/Render/Options/PageNumbers`` draws a footer in the bottom margin of every page.

| Setting | Values |
|---|---|
| ``MarkdownPDF/Render/Options/PageNumbers/position`` | `.bottomCenter`, `.bottomOutside` (right on odd printed numbers, left on even), `.bottomRight` |
| ``MarkdownPDF/Render/Options/PageNumbers/format`` | `.plain` (`3`), `.ofTotal` (`Page 3 of 12`), `.romanLowercase` (`iii`) |
| ``MarkdownPDF/Render/Options/PageNumbers/firstPageNumber`` | printed number of page one, default `1` |
| ``MarkdownPDF/Render/Options/PageNumbers/skipsFirstPage`` | no footer on the first page; it still counts |

The footer uses `0.8 * baseFontSize` in the regular font role, so documents that
embed fonts (including the automatically selected DejaVu) draw it in the same face
as their body. It is centred vertically in the bottom margin and never enters the
body area; a bottom margin smaller than twice the footer size throws
``MarkdownPDF/Render/Failure/pageNumbersNeedBottomMargin(minimum:actual:)``. With tagged PDF or
a conformance profile it is written as an artifact.

In `.ofTotal`, `N` is the printed number of the last page, `firstPageNumber +
pageCount - 1`. Footers are drawn after layout, in the margin, so they cannot move
content: the page count they print is exact without an extra layout pass. The table
of contents and index print the same labels (plain decimal for `.ofTotal`), so a
custom first number or Roman front matter stays consistent everywhere. Internal links
always target the physical page.

## Index

``MarkdownPDF/Render/Options/Index`` appends an index after the last page of content. Entries come
from two sources and merge when their folded terms are equal.

**Markers.** `{{index: term}}` in the Markdown text records the term on the page the
marker lands on and draws nothing. `{{index: main > sub}}` makes a sub-entry (the
text is split at the first `>`). A marker with an empty term is ignored: it renders
nothing and records nothing. Markers are recognized only while the index is enabled;
otherwise the text is literal. Inside fenced code and inline code they are literal.
A paragraph made only of markers takes no space and attaches to the next line drawn,
so it lands on the page that line lands on.

**Term list.** ``MarkdownPDF/Render/Options/Index/terms`` are matched as whole words, ignoring case
and diacritics, in paragraphs, list items, table cells, block quotes, and headings.
Only letters and digits continue a word, so `layer` matches in `(layer)`, `layer's`
and `layer-tree` but not in `layers`. A multi-word term matches across any whitespace,
including a line break, and counts on the page of its first word. Code blocks, inline
code, math, link destinations, footnote reference numbers, the table of contents, and
the index itself are not searched. A term that wraps across a page break inside a
single table cell is not seen.

**Variant forms.** A term lists variants separated by pipes:
`flattening|flatten|flattens|flattened`. The first form is the heading printed in
the index. Every form, the heading included, is matched as a whole word or phrase
with the rules above, so `flatten` never matches inside `flattening`. A page holding
several forms is listed once, and runs collapse to ranges as usual. White space
around a form is trimmed, a form that repeats an earlier one (ignoring case,
diacritics and white space) is dropped, and the same form under two headings records
under both. An empty form (`a||b`, a leading or trailing pipe, a lone `|`) makes the
render throw ``MarkdownPDF/Render/Failure/indexTermEmptyForm(term:)``; a term that is blank
altogether is still ignored. A literal pipe inside a form is written `\|`; a
backslash is an escape only before a pipe. Only the heading may be a `main > sub`
sub-entry, and later forms are the texts searched for under that sub-entry.
``MarkdownPDF/Render/Options/Index/Term`` parses and prints this text form. A term with no pipe is
one literal form, and a document that uses no pipes renders byte for byte as before.
The entry is sorted by its heading alone, never by its variants. As for a term
without variants, a heading none of whose forms occurs is not listed. Markers are
unchanged: `{{index: flatten}}` is its own entry, or merges with a heading spelled
the same.

**Order.** The index never uses platform locale collation, which differs between
Apple platforms and Linux. A term is folded by canonical decomposition, default
Unicode lowercasing, dropping combining marks, folding the undecomposable Latin
letters (`ae`, `oe`, sharp s, o with stroke, l with stroke, d with stroke, eth, thorn,
h with stroke, t with stroke) to ASCII, and collapsing whitespace. Folded terms
compare by Unicode scalar value, so punctuation sorts before digits before letters,
and letters of one script sort in code point order. Entries that fold equal are one
entry; if their spellings differ the first one seen is shown. Ties between distinct
spellings are broken by scalar value, so the order never depends on input order.
The fold uses the Unicode data of the Swift toolchain in use.

**Layout.** Entries sit under letter headings (`#` for digits and symbols). Each page
reference is an internal link, printed with the document's page labels; runs of
consecutive pages collapse to a range with an ASCII hyphen (`12-14`), and a range
links to its first page. Sub-entries are indented. The heading is an ordinary
level-one heading named by ``MarkdownPDF/Render/Options/Index/title``, so it appears in the outline
and, when enabled, in the table of contents with its page number. When nothing was
found, no index is written.

## Colophon

``MarkdownPDF/Render/Options/Colophon`` ends the document with a colophon: the last page or pages,
after the index. The index is otherwise always last, so a colophon merged in as an
ordinary source would land before it; the option puts it after.

The default text is a `Colophon` heading, the line `*Title* by Author.` built from
``MarkdownPDF/Render/Options/title`` and ``MarkdownPDF/Render/Options/author`` (with a title only the line is
`*Title*.`, with an author only `By Author.`, with neither it is left out), a
sentence saying the edition was typeset with MarkdownPDF, and the open-source link
`https://codeberg.org/MarkdownPdfHQ/MarkdownPDF`, drawn as visible text with a real
URI link annotation. The title and author are never read as Markdown.

``MarkdownPDF/Render/Options/Colophon/markdown`` replaces the default entirely, heading included;
its relative images resolve against ``MarkdownPDF/Render/Options/Colophon/assetsBaseURL``. Empty
custom text throws ``MarkdownPDF/Render/Failure/colophonTextEmpty``.

The colophon heading is an ordinary level-one heading: it reaches the outline and the
table of contents with its page number, its pages carry page numbers like body pages,
and the index does not search it. It takes part in the convergence loop below.

## Line spacing

A document meant to be read and marked up, such as a contract or a manuscript, is easier
on the page with looser lines. `MarkdownPDF.Render.Options/lineHeightScale` multiplies the line
height of every text element, including body text, lists, tables, block quotes and code,
on top of the theme's own `MarkdownPDF.Render.Options/ElementStyle/lineHeightMultiplier`. The default
of `1` leaves the layout, and so the page count, unchanged; a larger value spreads the
text over more pages, and the table of contents, index and page numbers follow because
they are derived from the final layout. The value is clamped to
`MarkdownPDF.Render.Options/lineHeightScaleRange`.

## Keeping items and sections together

A page breaks wherever the text reaches the bottom margin, so a list item can start on
one page and end on the next. In a resume or a reference card that reads badly: an
entry's last bullet, or the second half of one, lands alone at the top of a page.
`MarkdownPDF.Render.Options/keepTogether` names the units that stay whole:

- `MarkdownPDF.Render.Options/KeepTogether/listItems` keeps a list item, with its marker and any nested
  list, on one page. A heading directly above a list stays with the list's first item.
- `MarkdownPDF.Render.Options/KeepTogether/sections` keeps a heading and the blocks under it, up to the
  next heading of any level, on one page.

A unit that does not fit in what is left of the page moves to the top of the next page,
provided it fits on a page of its own. A unit taller than a page cannot be kept and
breaks as it does by default. A section too tall to keep still has its list items kept
when both members are set. The section that holds the table of contents is never kept.

The default is empty, which leaves the layout unchanged byte for byte, and a document in
which no unit meets the end of a page renders the same bytes with the option set. Moving
a unit leaves the room it did not fit in empty, so the page count can grow; the table of
contents, the index and page numbers follow because they are derived from the final
layout.

## HTML comments

``MarkdownPDF/Render/Options/IgnoreHTMLComments`` deletes HTML comments before parsing, so markers
that other tools read, such as `<!--print-only-->`, `<!--/print-only-->`,
`<!--say: spoken form-->` and `<!--audio: file.mp3-->`, do not print. The content
between a pair of markers stays. By default comments are drawn as text, as before.

- A comment runs from `<!--` to the first `-->` after it and may span lines.
- A comment that is never closed is not a comment; its `<!--` stays visible, so it
  cannot hide the rest of the document.
- A line left with nothing after a deletion disappears with its newline, so a marker
  on its own line does not split the paragraph, list, or table around it.
- Comments in fenced code blocks and inline code spans are literal text.
- `<!-- pagebreak -->` is kept: it is the page break marker.

## How the passes converge

The table of contents carries page numbers and occupies pages; the index records
which pages terms landed on and is appended after the body; the colophon follows the
index and so moves with it. The renderer lays the
document out, derives both again from the result, and repeats until a pass reproduces
its own input, at most six passes, then throws
``MarkdownPDF/Render/Failure/tableOfContentsDidNotConverge(maxPasses:)``. Decoded images are
cached for the duration of one render, so extra passes do not re-read figures.

## Conformance

PDF/UA-1 and PDF/A-2a output with page numbers keeps what those profiles require of
the file: the footers are artifacts outside the structure tree and are drawn in the
embedded font. The tests check those facts with the package's own reader; a full
conformance run is not verified, see `Docs/NOT-VERIFIED.md` in the repository. The generated
table of contents and index contain link annotations, which those profiles reject for
lack of `/Contents` and tagging; this is a property of the existing link output, not of
page numbers.
