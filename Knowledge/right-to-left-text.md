# Right-to-left text in the written file

MEASURED by `TextRoundTripTests`, 2026-12-14.

- Arabic and pointed Hebrew are shaped as a whole run and stored as they lie on the page, last letter first. This is on
  purpose: PDF readers reorder right-to-left text themselves, so a replacement text in reading order would come out
  reversed there (`HebrewShaperTests` pins the order of the `/ActualText` of a composed cluster).
- Unpointed Hebrew is stored one letter at a time, in reading order, each placed to the left of the one before.
- A reader that joins letters only rightward puts a space after every such letter. The library's reader joins a
  right-to-left letter that ends where the word starts.
- The writer wraps a shaped right-to-left run in `/VisualOrder BMC ... EMC`, a tag of this library. The reader turns
  round what is inside: the codes by their character map entries (a ligature's entry is already in reading order), an
  `/ActualText` by its scalars. Without the mark the order cannot be told from the positions: a mark is placed by its
  own moves.
- Hebrew points come back in the order the shaper draws them, canonically equivalent to the source.

MEASURED with PDFKit on macOS: its text of a right-to-left page is the same with and without `/VisualOrder`
(`VisualOrderPDFKitTests`). It gives plain Arabic as the source and pointed Hebrew canonically equivalent, but moves a
number that follows Arabic (an open gap, in `issues/`).

UNVERIFIED: what other viewers give when this text is copied.

## The order of a line of two directions

DOCUMENTED: Unicode Standard Annex 9 for Unicode 17. MEASURED 2026-12-17 by `BidiConformanceTests` and `BidiLineTests`.

- `MarkdownPDF.Bidi.Levels` gives every scalar its level, `BidiParagraphOrdering` makes runs of them, and `Layout.placedRuns` gives each piece of a line
  its place. The pieces are drawn in the order they are read, so the structure of a tagged document and its links do not know of the places.
- A space or a sign has no direction of its own. Between two parts of one direction it goes with them, else with the paragraph (N1, N2). An order that gives
  it to the paragraph always looks right for one word and turns two words round.
- The comma of "1,234" belongs to the number only between two digits of the same kind, and digits after an Arabic letter are Arabic ones (W2, W4).
- The direction of a paragraph is found once, where it is wrapped, and travels with its runs. A line must not find its own.
- A bracket has the code of the character that was written and the glyph of the other one, so copied text is right. Each such glyph needs a code of
  its own in the font: `Bidi.mirroredNumber`. A list of only the ASCII ones stopped the document at a «.
- A formula is one object (U+FFFC) for the order. Its parts stand from left to right.
- In a line of code a quote and `//` between two Hebrew words run with them. That is the algorithm, not a fault, and editors show the same.

## A paragraph of several lines

The levels belong to the paragraph, only the order is made for each line (L1, L2). `wrappedLines` breaks the paragraph and then asks for the levels of all its
lines at once; each run carries those of its text in `bidiLevels`. A run whose text is changed afterwards has none, and its line is then ordered by itself.

A control that nobody closes reaches to the end of the paragraph, so the lines after it can look odd: in a left to right paragraph, an open U+2067 makes every
further line run from right to left. That is not a fault to mend. DOCUMENTED, Unicode Standard Annex 9, revision 52: X8 ends embeddings, overrides and
isolates at the end of each paragraph; an isolate ends before that only at its matching U+2069 (X6a), an embedding or override at its U+202C (X7) or at the
U+2069 of the isolate it stands in. No rule ends one at a line: section 3.4 finds the levels first, breaks the lines, and does L1 to L4 for each line. The fault
was the opposite, a control that ended with its line. Held by `BidiOverLinesTests`.

The same holds without controls: between two numbers after a Hebrew word the comma belongs to the stretch from right to left, also when the line breaks behind it
(N1 counts a number as right to left).

## The side of a list, a quote and a note

`BidiParagraphOrdering.direction(of:)` gives blocks one side: that of the first letter with a direction in them. Code, formulas and charts decide nothing,
because they run from left to right whatever is around them. A whole list has one side, so that its marks stand below each other: `direction(ofItems:)` takes
that of most of its items, each asked by its own first letter. Items without one do not count, and with as many on each side the first letter decides. The first
letter alone sent an English list of three to the right because it began with a Hebrew word, its marks far from its text. MEASURED by
`RightToLeftListTests`: a list in Hebrew is the mirror of the same list in English to a hundredth of a point, nested ones too.

The mark of an item is drawn by a function of its own, not by the one that calls itself for nested lists: what that one keeps on the stack is there once for each
level.

## The conformance files

`BidiSampleTests` runs 73 lines of the two files with every test run. MEASURED 2026-12-17: 35 faults were planted in `Levels` and `Bracket`, one at a time,
for the rules P2, X2 to X10, BD13, BD16, W1 to W7, N0 to N2, L1 and L2. Each turns at least one line of the sample red, most five or more; the limit of 63
brackets, from below and from above, is held by one line each, because the files have no more. Only `BidiTest.txt` catches a fault in W1, W5, P2 or the isolates of L1:
`BidiCharacterTest.txt` is nearly all brackets, so one of the files is not enough.

To run the whole conformance files:

```sh
for file in BidiTest BidiCharacterTest; do curl -O https://www.unicode.org/Public/17.0.0/ucd/$file.txt; done
BIDI_CONFORMANCE=$PWD swift test --filter BidiConformanceTests
```

For another release of Unicode, get its `DerivedBidiClass.txt`, `BidiBrackets.txt` and `BidiMirroring.txt` and run `scripts/bidi-tables.swift`.
