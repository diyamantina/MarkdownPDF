---
title: "The cta tile refuses headingLevel and width, and is printed as its source"
state: closed
labels: [bug]
created: 2026-12-10
updated: 2026-12-10
---

Label: reproduced (`mdpdf` 0.5.0, the input below), and read in the source at `c4e650b`.

## What happens

Input:

    ```tile cta
    title: A title
    body: A body.
    primary: [Go](https://example.com/)
    headingLevel: 2
    ```

The PDF shows `Unsupported tile: the cta tile has no line headingLevel: use title, body, primary, secondary` followed by the source of the block. `width: wide` does the same. Without those lines the tile is drawn.

## What should happen

The tile is drawn. `headingLevel` and `width` are lines of the web page that the print can take or ignore, as the `hero` and `cards` tiles of the same parser do. TileDown accepts both on a `cta` tile (`Tiledown.Tile.CTARenderer.allowedProperties`), so a page that builds on the web prints as source in its PDF.

## Cause (read)

`cta` in `Sources/MarkdownPDF/TileBlockParser.swift` (line 151) allows only `title`, `body`, `primary` and `secondary`.

Severity: high. A finished document shows source code in place of its call to action.

## Done, 2026-12-11

`cta` takes both lines. The lists of `hero` and `cards` were compared with TileDown's `allowedProperties` and had the
same fault (`imageWidth`, `imageHeight`; the card's image description and size, icon lines and `id`): mended too, and
held by `TilePageLinesTests`. The lists are copied by hand, so a new line in TileDown still has to be added here.

Not done: the `callout` tile refuses any line but `title` and `body`, while the web page ignores other lines.

## Not checked before the fix

Whether other tiles differ from TileDown in the lines they allow. A test that compares the two lists for every tile would find them.
