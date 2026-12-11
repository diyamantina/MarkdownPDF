---
title: "A heading is left at the foot of a page when the picture after it fills a whole page"
state: closed
labels: ["bug"]
created: 2026-12-03
updated: 2026-12-11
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

## Done, 2026-12-11

A heading, or a run of headings, goes to the next page with the image or `flow` tile under it, and a picture too tall for
the page under its headings is scaled to the room left. This holds with and without `keepTogether`: images had the same
fault with the default options. `HeadingWithPictureTests` puts the heading at many places on a page and failed before the
fix; a Mermaid chart already stayed with its heading and is tested there too. The page was looked at once.

Not done: a picture inside a list or a quote is placed as before.
