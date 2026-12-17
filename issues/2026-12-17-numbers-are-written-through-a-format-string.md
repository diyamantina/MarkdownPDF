---
title: "Numbers are written through a format string, and most of the time goes there"
state: closed
labels: [performance]
created: 2026-12-17
updated: 2026-12-17
---

## What happened (reproduced)

Every number and every byte of text in a page went through `String(format:locale:)`, which reads its format again each time. Four fifths of the time to make a
PDF went there (a sample of a release build).

Seconds for a list of 8000 items, release build: plain 5.14, tagged 5.76, after the structure tree was mended.

## Mended

They are written with whole numbers: plain 0.92, tagged 1.68. The files are the same byte for byte. `PDFNumberTextTests` holds the format string as the answer
key, over half a million numbers with the halves and their neighbours, and all bytes.
