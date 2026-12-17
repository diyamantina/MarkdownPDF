# What changed in the documents when code marked by its indent was read

How it is read: `Knowledge/code-by-indent.md` of ExtendedMarkdown. Here is what it did to 12515 documents, MEASURED on 17 December 2026 by reading every word
and its place back from both builds.

90 documents changed, 29 of them have another number of pages. In 53 no letter changed: the lines only stand in a block of code now, where they ran together
before. The other 37, read one by one:

- 30 got signs back that had been taken for markup: stars in `s*x, -s*y`, underlines, accents, backslashes in paths, number signs, dollars. Three of them
  also have a list inside such code written as it stands, with its own marks.
- 2 have the same words in another order, and 4 repeat the head of a table on fewer pages, because tables break elsewhere.
- 1 lost text: two of its notes have the same label, and the second now owns all its paragraphs, which go with it
  (`issues/2026-12-17-the-second-note-of-one-label-is-lost.md`).
