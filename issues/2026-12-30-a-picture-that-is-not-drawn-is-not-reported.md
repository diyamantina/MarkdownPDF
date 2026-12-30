---
title: A picture that is not drawn is not reported
state: closed
labels: [bug, images]
created: 2026-12-30
updated: 2026-12-30
---

A picture is drawn when it is alone in its paragraph, or alone in the one link of it, and its file is a JPEG or a PNG that can be read. For every other
one its words are printed: `[Image: a gull]`, or the name of the file when it has no words. `renderWithReport` says nothing about it, so a program that
turns books into PDF cannot know. In one book of 519 pages it was so for 978 pictures, all of them within a line.

- [x] The report names each such picture: the reason, its words, its address, the source and its position there.
- [x] The report and the pages agree, for every place a picture can stand.

`Report.lostPictures`, held by `LostPictureReportTests`: 18 places and 5 kinds of file, each compared with the figures and the words of the pages. That
comparison found what the reading of the source had missed: a note is set as running text, so a picture alone in a note is not drawn either.
A lost picture makes no render fail, also with `undrawnCharacters` set to `.fail`: its words are on the page.
