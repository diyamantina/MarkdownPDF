# Which pictures are drawn

MEASURED (`LostPictureReportTests`: 18 places and 5 kinds of file, the report compared with the figures and the words of the finished pages;
`PicturesInLinesTests`: the matrix each picture is drawn with).

- A picture whose bytes are a JPEG or a PNG is drawn. Alone in its paragraph, or alone in the one link of it, it is as large as the page allows.
  Anywhere else it is one piece of its line.
- A piece of a line is a run with a size of its own, `PDFTextRun.isBox`, as an inline formula is. It must be asked for wherever a run is measured, cut, put in
  order or tagged: its text is not what is drawn. A place that forgets it draws the picture twice, as the rule for a closing mark at the end of a line did.
- It is at most 1.15 times the size of the letters high, 0.95 of it above their line. The smallest line height of a style is 1.15, so no line moves.
- The notes are drawn after the last source. Their pictures and labels are those of their own source, which has to be set again for each note.
- A quotation, a list or a table within a note is set as words only. A picture there is not drawn. The code of the drawing of paragraphs does not show
  this; the comparison with the pages did.

MEASURED (`PicturesAsBytesTests`):

- A picture given as bytes makes the same PDF as the file does. The key of the cache holds the position of the source for a given picture, since two sources
  can give different bytes under one address. For a file the key is its resolved place, so one file is read once for all sources.
