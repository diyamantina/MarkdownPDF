---
title: "The text of boxed tiles is hidden from a screen reader in a tagged PDF"
state: closed
labels: [bug, accessibility]
created: 2026-12-10
updated: 2026-12-10
---

Label: reproduced (`mdpdf` 0.5.0, the input below), and read in the source at `756181b`.

## What happens

Input, rendered with `mdpdf --tagged -o t.pdf t.md`:

    # Tiles

    ```tile callout
    title: Calloutheading
    body: Calloutbody with a [calloutlink](https://example.com/a).
    ```

    ```tile cta
    title: Ctaheading
    body: Ctabody words.
    primary: [Ctabutton](https://example.com/b)
    ```

The structure tree holds `H1` for the document heading and then two `Figure` elements, with the alternative texts `Note` and `Ctaheading`. Everything else inside the boxes is behind those two strings: a screen reader says the short text and never the body, the buttons or the links. The system's PDF reader gives one object replacement character for each box in place of its text. The two link annotations are on the page, but the tree has no `Link` element for them.

The same with the other tiles, each one `Figure` over all of its text:

| Tile | Alternative text | Not read |
|---|---|---|
| `callout` | `Note` | title, body, links |
| `cta` | the title | body, buttons |
| `hero` | the title, or `Introduction` | eyebrow, body, buttons |
| `cards` | `Cards` | every badge, title, body and link of the row |
| `pill` | `Status` | the label and the state |
| `timeline` | `Timeline event` | date, title and body of every event |
| `kpi` | `Figures` | every label, value, change and note |

## What should happen

Text is tagged as what it is: titles as headings or paragraphs, bodies as paragraphs, buttons and linked titles as `Link` elements with their annotations, a row of cards or a timeline as a list. The boxes, rails and arrows that are only decoration are artifacts. A `Figure` with an alternative text is for a picture that has no text of its own.

## Cause (read)

In `Sources/MarkdownPDF/MarkdownPDFRenderer.swift`, `drawCallout` (line 6325), `drawCTA` (6371), `drawHero` (6399), `drawCards` (6424), `drawPill` (6183), `drawTimeline` (6260) and `drawKPI` (6583) begin a `.figure` element and one marked content sequence around the whole box. Inside it `drawRuns` cannot open marked content of its own (`markedContentDepth` is not zero), so no `Link` element is made for a linked run.

Severity: high. In a tagged document the content of these blocks cannot be reached with VoiceOver, and the link of a button is not in the tree.

## Done, 2026-12-11

The seven tiles of the table draw their boxes, rails and arrows as artifacts and their words as `P` elements, with
`Link` elements for linked runs and `L`, `LI`, `LBody` for cards, timeline events and figures. `TileTaggingTests` reads
the structure tree of each. VoiceOver and a PDF/UA validator were still not run.

## Not checked

VoiceOver itself was not run. The `progress` tile (its alternative text holds the name and the numbers) and the `flow` tile (its alternative text lists the edges, which would leave out a node with no edge) were read in the source only and are not counted in this fault. No PDF/UA validator was run.
