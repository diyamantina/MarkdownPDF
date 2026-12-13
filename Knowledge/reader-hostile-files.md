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
