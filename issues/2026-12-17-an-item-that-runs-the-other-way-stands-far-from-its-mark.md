---
title: "An item that runs the other way than its list stands far from its mark"
state: open
labels: [enhancement]
created: 2026-12-17
updated: 2026-12-17
---

## What happens

A list has one side, that of most of its items. An item whose first letter has the other direction keeps its own: its text begins at the other edge of the page,
and the mark stands alone. In an English list that is an item that begins with a Hebrew word, in a Hebrew list one that begins with a Latin name.

![Three lists. In the first two, in English, the item that begins with a Hebrew word stands at the right edge and its bullet at the left. In the third, in Hebrew, the item that begins with "Swift" stands at the left edge and its bullet at the right.](2026-12-17-an-item-that-runs-the-other-way-stands-far-from-its-mark.png)

It was so before lists had a side: the text of every paragraph finds its direction by its own first letter, rule P2 of Unicode Standard Annex 9.

Seen on 2026-12-17 in one of the documents compared, notes about text of two directions: the third item of an English list begins with Hebrew letters.

Severity: low. Nothing is lost, and the order of the words is that of the annex.

## Wanted

A decision, after a reader of Hebrew or Arabic has seen the pages:

1. the item stays in its own direction and begins at the side of its mark. The order of the sentence stays right. Cost: an item of several lines in Hebrew is set
   from the left edge, so its lines end and do not begin below each other;
2. the item takes the direction of its list, as on a web page, where the text of an item has the direction of what it stands in. Cost: a whole sentence is ordered
   by the wrong direction, its full stop and its brackets with it.
