---
title: A picture within a line is not drawn
state: closed
labels: [enhancement, images]
created: 2026-12-30
updated: 2026-12-30
---

A sign of a formula, a flag or a key is often a small picture between words. `[Image: ...]` is printed for it, in a line, a heading and a cell.

- [x] It is drawn within the line, on the line of the letters, and no higher than the line allows.
- [x] Its words are the alternate text in a tagged PDF.

Held by `PicturesInLinesTests`. A pixel is a point, up to 1.15 times the size of the letters; what is higher is made lower with its shape kept, so no line
moves. A photograph within a line is therefore small: one that is to be seen stands in a paragraph of its own. What a quotation, a list or a table of a note
holds is set as words only, and a picture there is reported.

Looked at by eye on 30 December 2026, one page on white, drawn with Core Graphics, invented pictures with a frame and a cross:

- A small one stands between its words in a paragraph, a heading, a list, a quotation, before a comma and in brackets. Nothing is cut, turned or laid over
  letters. In two lines one under the other the pictures almost touch.
- One wider than the line gets a line to itself, as wide as the text, and the words go on below it.
- In a link it stands within the words, which keep their colour and underline.
- In a table it stands in its cell. A wide one makes its column wide and leaves the others narrow.
- A tall one, ten times as high as wide, becomes a stroke in which nothing can be made out. That follows from the height of the line and is not reported.
