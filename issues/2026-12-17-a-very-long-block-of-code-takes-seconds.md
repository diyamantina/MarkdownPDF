---
title: "A very long block of code takes many seconds"
state: open
labels: [performance]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (measured)

One block of 20000 lines of Swift takes 17 to 19 seconds in a release build, without colour; with colour 19 to 20. The file has 18 MB without colour. It was
one document, nine runs, twice, on a machine that did little else.

Not measured: where the time goes, and whether it grows with the length or with its square. A block of 5900 lines took about 2 seconds in a debug build on
another machine, which hints at more than the length.

Severity: low to medium. Nobody prints such a block often, but a book of listings has the same amount of text.

## Wanted

The time for blocks of 2500, 5000, 10000 and 20000 lines, and the part that grows fastest named and mended.

## Acceptance

The time grows with the length, held by a test that counts the time of its own thread, as the one of the lexer does. No page changes.
