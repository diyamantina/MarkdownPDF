# The subset of a CFF font

- DOCUMENTED (PDF 32000-1, 9.7.4.2): under a `CIDFontType0` the CID is the glyph number when the program is not CID-keyed, and is
  looked up in the charset when it is. So a subset can be a CID-keyed program whose charset gives each glyph its old number: the
  page content, `/W` and `/ToUnicode` stay as they are. Held by `CFFNameKeyedSubsetTests`.
- MEASURED 2026-12-17: all glyphs of the bundled Latin Modern Math, with their subroutines put in line, give the same outlines as
  the whole face, read by an interpreter that shares no code with the subsetter.
- A charstring is a program for a stack machine. Putting its subroutines in line needs the stack only to find the number of the
  subroutine and to count the hints, which give the length of a mask. Arithmetic breaks both: what `add` leaves is known only by
  running it. Such a glyph is refused and the font goes out whole.
- `endchar` with four operands draws two other glyphs by their codes in the standard encoding. A program without names cannot
  hold that. Refused as well.
- A limit on the depth of calls is not enough: subroutines that each call the next one many times are read for minutes and draw
  nothing. So the bytes read for one glyph are counted, and the bytes read for all of them may not pass the size of the font. The
  second limit is also the honest one: the subset of all glyphs of Latin Modern Math is larger than the font (738 KB against 652),
  because the subroutines are there to save room.
- What the top dictionary says about drawing has to go over or be refused: `FontMatrix`, `PaintType`, `CharstringType`. An entry
  left out means its default, and the font then draws something else without any error.
- `Int` has 32 bits on wasm32. An offset of a damaged font is compared with the size of the table before anything is added to it.
  UNVERIFIED there: the tests ran on 64 bits and see only that the offset is refused.
- The private dictionary is copied as the font writes it, without the place of its subroutines. Its widths may be real numbers
  and its hints matter to a reader that fits glyphs to pixels, so reading and writing it again would only lose something.
