---
title: "Bidirectional order is checked by hand cases only"
state: open
labels: ["gap"]
created: 2026-12-13
updated: 2026-12-13
---

## What happens

`BidiParagraphOrderingTests` holds a few cases worked by hand. The Unicode data set for the bidirectional algorithm
(UAX 9 conformance files) is not run, so nothing says which of its cases the paragraph ordering meets.

## Acceptance

The conformance cases of one Unicode release are run, each classified as passed, failed, unsupported (explicit
controls) or intentionally divergent, with the counts printed.

## Oracle first

The reference is the Unicode conformance file. Planted fault: a reversed run order must turn cases red.
