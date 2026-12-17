---
title: "The bullet of an item that begins with a quote stands on a line of its own"
state: open
labels: [bug]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (reproduced)

`- > A quote.` draws the bullet, and the text of the quote about 6 points lower, so the two do not stand on one line. The space above a quote is added after the
mark is drawn. It is the same in English and in Hebrew.

Severity: low.

## Acceptance

The baseline of the mark is that of the first line of the quote, read from the page, for a bullet, a number and the box of a task.
