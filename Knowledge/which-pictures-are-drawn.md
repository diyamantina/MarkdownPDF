# Which pictures are drawn

MEASURED (`LostPictureReportTests`: 18 places and 5 kinds of file, the report compared with the figures and the words of the finished pages).

- A picture is drawn when it is alone in its paragraph, or alone in the one link of it, and its bytes are a JPEG or a PNG. `StandaloneImage` is that
  question, and the drawing and the report both ask it.
- In a note no picture is drawn, not even one that stands alone: a note is set as running text, whatever blocks it holds. The code of the drawing of
  paragraphs does not show this; the comparison with the pages did.
- A quotation and a list item draw theirs.

MEASURED (`PicturesAsBytesTests`):

- A picture given as bytes makes the same PDF as the file does. The key of the cache holds the position of the source for a given picture, since two sources
  can give different bytes under one address. For a file the key is its resolved place, so one file is read once for all sources.
