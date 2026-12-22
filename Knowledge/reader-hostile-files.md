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
