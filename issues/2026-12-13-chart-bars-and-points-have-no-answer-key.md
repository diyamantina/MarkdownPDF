---
title: "Bar heights and the positions of line and scatter points have no answer key"
state: open
labels: ["gap", "before-1.0"]
created: 2026-12-13
updated: 2026-12-13
---

## What happens

Chart tests hold labels, legends, titles, axis ticks and the arcs of a doughnut. No suite compares the height of a
bar, or the position of a line or scatter point, with a value computed from the data. A chart could draw the wrong
data with every test green.

## How to see it

The `Chart*Tests` suites and `MarkdownPDFRendererTests` ("Renders native chart blocks and preserves labels") check
text and, for the doughnut, arcs.

## Acceptance

For each chart kind the drawn marks are read back from the file and compared with a closed form from the data, over
enumerated and seeded charts.

## Oracle first

The reference is the closed form: axis domain, plot rectangle and value give the mark's position. Planted fault: a
mark moved or scaled wrongly must be seen.

## Comments

### 2026-12-13

Required for 1.0. The owner's words: "yes, require the chart check for 1.0".
