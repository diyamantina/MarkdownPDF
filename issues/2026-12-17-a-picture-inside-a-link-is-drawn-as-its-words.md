---
title: "A picture inside a link is drawn as its words, not as a picture"
state: closed
labels: [enhancement, images]
created: 2026-12-17
updated: 2026-12-17
---

## What happens

`[![A grey box](box.png)](https://example.com/)` alone in a paragraph gives `[Image: A grey box]` as a link to the right address. The picture is
not drawn, though the file is there: `renderStandaloneImage` draws a paragraph that holds one picture and nothing else, and here the paragraph
holds a link.

Before the parser read links by CommonMark 6.3 the link was lost and the address of its picture took its place, so this could not be seen.

## Expected

The picture is drawn as it is without the link, and the link covers it. In a tagged file the figure stands inside the link, with the words of
the picture as its alternative text.

## Who meets it

Book covers and shop buttons that lead somewhere, and the badges at the head of a README.

## What mended it

A link that holds one picture and nothing else is drawn as that picture, in the same place and size as without the link, and the link covers
exactly its area. In a tagged file: a paragraph, the link, the figure, and one reference to the annotation beside the figure.

A picture that cannot be drawn (it is on the web, or the file is missing) leaves its words as the text of the link, with no `[Image: ...]`
around them. The same holds for a linked picture among other words, which is still not drawn. Tests: `PDFLinkedImageTests`.
