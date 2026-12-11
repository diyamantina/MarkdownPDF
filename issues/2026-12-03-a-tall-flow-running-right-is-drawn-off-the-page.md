---
title: "A tall flow running right is drawn off the bottom of the page"
state: closed
labels: ["bug"]
created: 2026-12-03
updated: 2026-12-03
---

## What happens

A flow tile that runs right is scaled only to the width of the page. A graph with many nodes in one column is taller than
a page, so its lower boxes are drawn below the page and cannot be seen or printed.

## How to see it

Render a flow with the thirty lines `edge: root -> leaf1` to `edge: root -> leaf30` and read the PDF back with
`PDFDocumentReader`: there are 2 pages, and the lowest word is at y = -1103.

## Expected

The whole picture is inside a page, for example by scaling it to the page height as well, as a flow with
`direction: down` is.

## Done, 2026-12-11

A flow is scaled to the height of the page in both directions, and the title stays with its picture. Held by
`TileFlowTests` with the thirty edges above. The text in a picture shrunk this way is small; the page was not looked at.

## Where

`drawFlow` in `Sources/MarkdownPDF/MarkdownPDFRenderer.swift`. The behaviour is older than `direction: down`.
