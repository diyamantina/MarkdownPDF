---
title: "A control of direction ends with its line"
state: closed
labels: [gap]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (read, not reproduced)

Each line is ordered by itself, with the direction of its paragraph. By UAX 9 the levels belong to the whole paragraph, and only the order is made for
each line. So an embedding, an override or an isolate that is opened in one line has no effect in the next one, and a sign at the edge of a line does not
see the word on the other side of the break.

Severity: low. Such controls are rare in Markdown, and a sign at the edge goes with the paragraph, which is most often right.

## Acceptance

The levels are made where a paragraph is wrapped and travel with the pieces. A paragraph with an override over three lines reads the same as the
algorithm says for it.

## Done

Reproduced first: an override over three lines turned only the first one round. Now the levels are made for the whole paragraph after it is broken into lines, and
each run carries its own. Held by `BidiOverLinesTests`.

A line the writer ends, with two spaces or a backslash, belongs to the same paragraph: what is open goes on.
