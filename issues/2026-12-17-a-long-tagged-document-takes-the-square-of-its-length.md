---
title: "A long tagged document takes the square of its length"
state: closed
labels: [bug, performance]
created: 2026-12-17
updated: 2026-12-17
---

## What happened (reproduced)

The structure tree of a tagged document was copied for every element and every piece of text that was added to it. A document of several megabytes took
many minutes.

Measured in a release build, a list of items with bold text and a link in each, seconds for the plain and the tagged document:

| Items | Plain | Tagged before | Tagged after |
|---:|---:|---:|---:|
| 1000 | 0.67 | 0.99 | 0.72 |
| 2000 | 1.35 | 2.47 | 1.45 |
| 4000 | 2.73 | 6.92 | 2.84 |
| 8000 | 5.39 | 21.98 | 5.76 |

Severity: medium. Nothing was wrong on the page.

## Mended

The tree is changed where it stands. The files are the same byte for byte at all five lengths, plain and tagged. No test holds the time: a clock in a test
fails on a busy machine, and the copies cannot be counted from outside.
