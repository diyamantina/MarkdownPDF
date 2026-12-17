---
title: "Bidirectional order is checked by hand cases only"
state: closed
labels: ["gap"]
created: 2026-12-13
updated: 2026-12-17
---

## What happens

`BidiParagraphOrderingTests` holds a few cases worked by hand. The Unicode data set for the bidirectional algorithm
(UAX 9 conformance files) is not run, so nothing says which of its cases the paragraph ordering meets.

## Acceptance

The conformance cases of one Unicode release are run, each classified as passed, failed, unsupported (explicit
controls) or intentionally divergent, with the counts printed.

## Oracle first

The reference is the Unicode conformance file. Planted fault: a reversed run order must turn cases red.

## Done 2026-12-17

`BidiConformanceTests` runs both files of Unicode 17: 91707 and 770241 cases, all passed, none left out. The planted fault came by itself: with rule W4 not
reached for Arabic numbers 4 and 165 of them failed. What the old order did wrong is in `2026-12-17-words-and-numbers-change-places-in-mixed-lines.md`.
