---
title: "The CommonMark examples are not run as a set"
state: closed
labels: ["gap"]
created: 2026-12-13
updated: 2026-12-17
---

## What happens

The parser (the `ExtendedMarkdown` package) cites CommonMark by section for HTML blocks, link destinations and code
spans and tests chosen cases. The examples of the specification are not run as a whole, so which of them this reader
meets, and where it differs, is unknown.

## Acceptance

Every example of one version of the specification is run against the parser and classified as matching, failing,
unsupported or intentionally divergent, with the counts printed. The work lives in the parser's repository; this file
records that the library's answer key depends on it.

## Oracle first

The reference is the example list of the specification. Planted fault: a changed block rule must move examples out of
the matching class.

## Done 2026-12-17

`ExtendedMarkdown` runs all 652 examples of CommonMark 0.31.2 in `SpecificationTests`: 574 read the same, and 78 differ, each under its reason. The table of
the reasons is `Knowledge/specification-examples.md` there.
