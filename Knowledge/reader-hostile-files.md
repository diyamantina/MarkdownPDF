# The reader and files made to hurt it

MEASURED 2026-12-13, held by `PDFReaderHostileCorpusTests`.

- A few bytes can stand for any amount of work: deflate expands about a thousand times, one `bfrange` or one `/W` range
  names up to 65536 codes in about twenty bytes, and a page that lists one stream many times multiplies it. Each is
  bounded by `PDFReadObjects.Limits`, and a bound is asked before the work, not after.
- `Int(_:)` of a number read from a file traps when no integer holds it. `PDFReadValue.integer(_:)` is the way in; the
  link `/StructParent` had gone around it.
- A check that a damaged file is reported proves nothing while the undamaged file it is made from is reported too. The
  corpus holds the unchanged file to no structure issues: a wrong `/Length` in the hand-written file had made every such
  check pass.

## A stream that lost its last byte

MEASURED 2026-12-23 on a file of 431 pages made in 2003 and saved again by another program: 15 of its 5171 `FlateDecode` streams stop one byte early, and
no other is damaged. In all 15 the missing byte is the last of the Adler-32 checksum and would be 10 or 13. The program that saved the file took it for
the end of line before `endstream` and wrote a `/Length` one too small. Why only these 15 were cut is UNVERIFIED.

The data is whole, so the reader tries the two bytes and lets the full checksum decide (`PDFReaderShortStreamTests`). Skipping the stream would lose a
page, and dropping the check would let damaged text through.

## Text shown in small pieces

MEASURED 2026-12-23 on the same file: 426457 `Tj`, 416466 `Tc`, 17273 `TD` and no `TJ`. The program that made it shows one to three letters at a time and
sets the character spacing to 0.12, 0 or -0.12 between them, so that rounded steps add up to the true width.

The reader had one place for the start of the line and for the pen, so every piece of a line stood on the first one, and the test of the gap between
letters ended the word at each. The bound of that test was right. DOCUMENTED (ISO 32000-1, 9.4.2 and 9.4.4): `Td` counts from the start of the line; showing
text moves the pen by the advance, the character spacing, the word spacing after the one-byte code 32, and back by the numbers of a `TJ`, all times the
horizontal scale. Held by `PDFReaderTextPlacementTests`.

Such words can still run together where the file itself has no space at the end of a printed line: `onekind`. The system's reading gives the same.

`q` can nest as deep as the file is long. A copy of the state for each would take a multiple of the file, so 256 are kept and the deeper ones only counted:
each `Q` still finds its level, and the text is read. What a level beyond the limit changes is not undone.

## What stands at the end of a recursion

MEASURED 2026-12-23: the walk through the page tree read the content of a page where it found it, 128 levels deep at most. That passed on a stack of 384 KB
until the loop over the content got four more operators; then the same file ended the process with signal 10. The walk now only collects the pages, and they
are read one after another when it is over. `PDFReadTreeDepthTests` holds it. A depth limit is right only for what the recursion itself carries.
