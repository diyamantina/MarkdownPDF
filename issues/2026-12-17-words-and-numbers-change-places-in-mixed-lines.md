---
title: "Words and numbers change places in a line of two directions"
state: closed
labels: [bug]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (reproduced, `BidiParagraphOrdering.order`)

- Two Hebrew words in an English sentence stand in the wrong order: the second one is read first.
- "hello world" in a Hebrew sentence is drawn "world hello".
- "1,234" in a Hebrew sentence is drawn "234,1". A reader sees another number.
- A line with a second style, a link, code or a formula in it is not ordered at all: its words, and the letters of each word, run from the left.
- Each line decides its direction by its own first letter. A line of a Hebrew paragraph that begins with an English word stands at the left.
- A mark such as U+200F in a line with Hebrew stops the whole document.
- A bracket among Arabic or pointed Hebrew letters is not turned round.
- Lines of code are never ordered.

The same holds for Arabic. One word alone, or a line of one direction, is right.

## Cause (read)

Every space and every sign takes the direction of the paragraph. By the Unicode algorithm (UAX 9, rules W4 and N1) a sign between two parts of the same
direction takes theirs, and a comma inside a number belongs to it. The hand-written cases held only single words.

Of the 91707 cases of Unicode 17 five have neither a given direction nor a control: none of the five passes.

Severity: high for Hebrew and Arabic. A wrong number is worse than a wrong look.

## Acceptance

All cases of `BidiCharacterTest.txt` of one Unicode release pass, or stand in a list with their reason.

## Mended 2026-12-17

`MarkdownPDF.Bidi.Levels` is the whole algorithm for Unicode 17, with its tables made by `scripts/bidi-tables.swift`. All 91707 cases of
`BidiCharacterTest.txt` and all 770241 of `BidiTest.txt` pass, none is left out. `BidiLineTests` reads the order from the written page; with the engine
before it 26 of its checks fail.

The conformance files are not in the repository. Their licence, the Unicode License v3, allows it, but they are 14 MB. `BIDI_CONFORMANCE` names a folder
with them, see `Knowledge/right-to-left-text.md`. The licence stands in `Docs/unicode-license.txt`, since the tables are made from such files.

Still open, in files of their own: a control that is opened in one line and closed in another, and the marks of lists.
