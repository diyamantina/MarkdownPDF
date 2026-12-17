---
title: "Words and numbers change places in a line of two directions"
state: open
labels: [bug]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (reproduced, `BidiParagraphOrdering.order`)

- Two Hebrew words in an English sentence stand in the wrong order: the second one is read first.
- "hello world" in a Hebrew sentence is drawn "world hello".
- "1,234" in a Hebrew sentence is drawn "234,1". A reader sees another number.

The same holds for Arabic. One word alone, or a line of one direction, is right.

## Cause (read)

Every space and every sign takes the direction of the paragraph. By the Unicode algorithm (UAX 9, rules W4 and N1) a sign between two parts of the same
direction takes theirs, and a comma inside a number belongs to it. The hand-written cases held only single words.

Of the 91707 cases of Unicode 17 five have neither a given direction nor a control: none of the five passes.

Severity: high for Hebrew and Arabic. A wrong number is worse than a wrong look.

## Acceptance

All cases of `BidiCharacterTest.txt` of one Unicode release pass, or stand in a list with their reason.
