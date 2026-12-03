---
title: "A heading is left at the foot of a page when the picture after it fills a whole page"
state: open
labels: ["bug"]
created: 2026-12-03
updated: 2026-12-03
---

## What happens

A heading is followed by a picture that is scaled to the full height of a page. The picture goes to the next page and the
heading stays at the foot of the page before, also with `PDFOptions.keepTogether = .sections`: the two together fit on no
page, so nothing is moved.

## How to see it

Render, with `keepTogether = .sections`, a page of some text, a heading `## A long chain`, and a flow with
`direction: down` and a chain of fifteen steps. Seen 2026-12-03 on the pages drawn with `pdfpage`: the heading is the
last thing on page 1 and the flow is alone on page 2.

## Expected

The heading is on the page of its picture, for example because the picture is scaled to the room left under the heading.

## Not checked

Whether a Mermaid diagram or an image of full page height does the same.
