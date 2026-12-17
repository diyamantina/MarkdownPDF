---
title: "The marks of a Hebrew or Arabic list stand at the left"
state: closed
labels: [gap]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (reproduced)

The text of a list item in Hebrew begins at the right margin, and its bullet or number stands at the left one, with the whole page between them. The
bar of a quote stands at the left as well, and the columns of a table in Hebrew run from left to right.

Severity: medium for documents in Hebrew or Arabic.

## Acceptance

In a list whose item runs from right to left the mark stands at the right of it and the text is set in from the right. The bar of such a quote stands at
the right. For tables the choice is written down: a web page turns the columns only when the whole document is marked as running from right to left.

## Done

Quotes and footnotes take the side of the first letter in them that has a direction, and a list that of most of its items. The full stop after a number stands at
its left. Held by `RightToLeftListTests`.

Decided for tables: the columns keep the order they are written in, as on a web page that is not marked as a whole.

Not yet: `2026-12-17-a-picture-alone-in-a-hebrew-item-stands-at-the-left.md` and `2026-12-17-entries-of-the-contents-in-hebrew-stand-at-the-left.md`.
