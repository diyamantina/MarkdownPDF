---
title: "Bar heights and the positions of line and scatter points have no answer key"
state: closed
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

### 2026-12-13, done

`ChartMarkPositionTests` reads gridlines, axis numbers and marks back from the file and compares bars, line points over
numbers and over categories, scatter points and pie slices with the closed form, over 32 data sets (doughnut arcs are
in `ChartDoughnutTests`). A bar drawn 1 percent short is seen. It found two faults, both fixed: the points of a line
chart with `categories` were not over their names, and axis numbers were rounded until they were false (`0, 0, 0`, or
`10.1` twice). Also found, filed apart: an untitled chart draws its legend inside the plot. Not checked here: the
numbers written in a pie legend, which round a very small value to 0.
