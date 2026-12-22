---
title: The reader refuses a whole file for one byte that is missing from a checksum
state: closed
labels: [bug, reader]
created: 2026-12-23
updated: 2026-12-23
---

A book of 431 pages ended in "a FlateDecode stream does not inflate". Other readers show it. 15 of its 5171 compressed streams lack the last byte of the
checksum, always a 10 or a 13: a program that saved the file took it for an end of line.

## Fixed

The reader puts the byte back when the checksum proves it, and `structureIssues(in:)` names the stream. A missing byte of another value, two missing bytes
and changed data are refused as before. `PDFReaderShortStreamTests`, with a file made by hand. The cause and the counts are in
`Knowledge/reader-hostile-files.md`.
