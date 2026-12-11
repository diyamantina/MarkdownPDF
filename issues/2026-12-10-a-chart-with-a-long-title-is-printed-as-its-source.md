---
title: "A chart whose title is wider than the page is printed as its source"
state: closed
labels: [bug]
created: 2026-12-10
updated: 2026-12-10
---

Label: reproduced (`mdpdf` 0.5.0, the input below), and read in the source at `c4e650b`.

## What happens

Input, A4 with the default margins:

    ```chart
    type: bar
    title: A deliberately long chart title that cannot possibly fit on one single line of an A4 page with the normal margins of this tool
    categories: One, Two
    series: Value = 1, 2
    ```

No chart is drawn. The PDF shows `Unsupported chart: chart title is wider than the content area` followed by the source of the block. A Mermaid `pie title ...` with a long title does the same, with `Unsupported Mermaid chart:`.

## What should happen

The title is wrapped over as many lines as it needs and the chart is drawn.

## Cause (read)

`chartRenderPlan` in `Sources/MarkdownPDF/MarkdownPDFRenderer.swift` (lines 2254 to 2257) refuses the whole chart when the title measured on one line is wider than the content area less 16 points.

Severity: high. A reader gets source code in place of the figure, and the writer is not told unless the PDF is read.

## Done, 2026-12-11

The title is wrapped, and the chart is as much taller as its further lines need. `ChartLongTitleTests` holds it for a
bar chart, a line chart and a Mermaid pie. The drawn page was not looked at. Long category labels still refuse the
chart, as before.

## Not checked before the fix

Long category labels, series names and axis labels.
