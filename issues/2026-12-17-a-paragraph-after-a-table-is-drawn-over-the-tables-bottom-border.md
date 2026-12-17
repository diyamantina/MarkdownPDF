---
title: "A paragraph after a table is drawn over the table's bottom border: no gap"
state: closed
labels: ["bug"]
assignees: []
created: 2026-12-17
---

Status as of 2026-12-17. Host main read: e924aeaa3ce5a2852bf87b8e8a6c064672fe5437. mdpdf 0.5.0.

## What happens

A paragraph that follows a table starts at the table's bottom edge. The top of the first line of text is drawn on the bottom border of the last row, so the line looks as if it is glued to, or struck by, the table. Seen on screen by the owner in a slide deck.

## Reproduce

File `t.md`:

```
| Name | Value |
| --- | --- |
| one | 1 |
| two | 2 |

A sentence after the table.
```

```
mdpdf --page-size 960x540pt --margin 40pt --font-size 20 --embedded-fonts dejavu t.md -o t.pdf
pdfpage t.pdf 1 t.png --dpi 72 --standin-dir <MarkdownPDF>/Sources/MarkdownPDF/Fonts
```

Seen in `t.png` (960 x 540): the table's last border is at y about 137, and the paragraph's text starts at y about 133, over it. The other blocks of the page (heading, list, quote, code) are expected to have a gap before the next block; a table has none after it.

## Not known

- Whether the gap is missing in the table's own layout (the block's bottom margin is 0) or the next paragraph's top margin is dropped after a table. Not looked at in the source.
- Whether it depends on the page size, the font size or `--embedded-fonts`; the reporter used the options above and the repro uses the same.
- Whether a heading, list or code block after a table has the same fault: not tried.

## Workaround in use

A paragraph holding the single character U+2800 between the table and the text. A line of non-breaking spaces is dropped, and `&nbsp;` is printed literally.

## What done looks like

A test that renders a table followed by a paragraph and holds the gap between the table's bottom border and the top of the text to the value the layout gives the other blocks (read from the same layout rule, not a number made up), for each kind of block that can follow a table; an exact picture or a measured box, not a look.

## Cause and mend, 2026-12-17

After a table the layout went 12 points down, whatever the size of the text. That is the place of the next line's baseline, not of its top, so
the letters took the gap: 3.75 points were left at 11 points, and at 20 points the letters stood 3 points over the border. Code blocks had the
same fault and were mended with a rule: the space after the box equals the space before it. Tables now follow that rule, 16.89 points at a text
size of 11, above and below. It holds for every block that can follow: paragraph, lists, headings, code, quote, formula, HTML, picture, a second
table. Held by `TableSpacingTests`, measured in the content stream.
