---
title: A picture can be given as bytes
state: open
labels: [enhancement, images]
created: 2026-12-30
updated: 2026-12-30
---

The pictures of a source are read from a folder, `assetsBaseURL`. A program that has them in memory, out of an EPUB or an archive, has to write them to
the disk first and to remove them after. The cover can be given as bytes already, `Cover.ImageSource.data`.

- [ ] A source can carry its pictures by address, beside the folder.
