---
title: A picture can be given as bytes
state: closed
labels: [enhancement, images]
created: 2026-12-30
updated: 2026-12-30
---

The pictures of a source are read from a folder, `assetsBaseURL`. A program that has them in memory, out of an EPUB or an archive, has to write them to
the disk first and to remove them after. The cover can be given as bytes already, `Cover.ImageSource.data`.

- [x] A source can carry its pictures by address, beside the folder.

`Input.Source.images`, held by `PicturesAsBytesTests`: the PDF is the same, byte for byte, as with the file in a folder. Two sources can give different
pictures under one address. The text of the colophon still takes its pictures from a folder only.
