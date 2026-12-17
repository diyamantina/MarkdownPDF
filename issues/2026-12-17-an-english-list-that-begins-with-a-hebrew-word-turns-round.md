---
title: "An English list that begins with a Hebrew word turns round as a whole"
state: open
labels: [enhancement]
created: 2026-12-17
updated: 2026-12-17
---

## What happens

One list has one side, that of the first letter with a direction in it. When the first item of an English list begins with a Hebrew or Arabic word, the whole
list stands at the right: every bullet, also those of items that are English from end to end. Change the first two items round, and the list stands at the left.

![Two lists of the same three English sentences. In the first, whose first item begins with a Hebrew word, all bullets are at the right and the English items keep away from them, at the left margin.](2026-12-17-an-english-list-that-begins-with-a-hebrew-word-turns-round.png)

```markdown
- שלום is said when people meet and when they part, and it also means peace.
- The word for a book is ספר, and it is read from right to left.
- A house is called בית, which is also the name of the second letter.
```

The sentence of the first item is ordered from right to left as well, with its full stop at the left end. That is rule P2 of Unicode Standard Annex 9 for a
paragraph nobody gives a direction, and it was so before lists had a side.

MEASURED 2026-12-17: among 12515 documents three change with the sides of lists. On the pages of them that were drawn, only lists of one item turned.

Severity: low. Nothing is lost, and it needs an English list whose first word is Hebrew or Arabic.

## Wanted

A decision how a list, and perhaps a paragraph, finds its side:

1. the first letter, as now;
2. the side of most of its items;
3. the language of the document, when it is given, and the first letter only without one. The annex leaves room for this: HL1 lets a higher protocol set
   the level of a paragraph.

A reader of Hebrew or Arabic should see the pages of each before one is taken.
