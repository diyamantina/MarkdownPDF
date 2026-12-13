---
title: "A chart without a title draws its legend inside the plot"
state: closed
labels: ["bug", "before-1.0"]
created: 2026-12-13
updated: 2026-12-13
---

## What happens

In a bar, line or scatter chart with no `title`, the legend is placed as if a title of one line were above it. Its
swatches lie between the two topmost points of the plot, where the tallest bar or highest point is, and a long legend
runs across them. With a `y-label` the label shares that room.

Reproduced on 2026-12-13 at `dcada7a`: a bar chart with two series and no title has its plot top at y 749.89 and its
legend swatches from 741.89 to 749.89 (`drawBarChart`, `drawLineChart`, `drawScatterChart` pass the legend
`topY - chartTitleHeight(lines) + chartTitleHeight(lines.prefix(1))`, which is short by 18 points when there is none).

## Acceptance

Over charts with and without a title and a `y-label`, no legend swatch or legend text overlaps the plot or the
y label. The legend of a chart with a title stays where it is.

## Severity

Visible on every untitled chart with a high value at the left.

## Comments

### 2026-12-13

Fixed: the legend is placed from where the title's room ends, so it stands the same distance above the plot with a
title and without one; titled charts are drawn as before. Test `legendIsAboveThePlot`, seen failing first.
