---
title: "An address that would run something is a link in the PDF"
state: closed
labels: [bug, security]
created: 2026-12-17
updated: 2026-12-17
---

## What happened (reproduced)

`[a](javascript:alert(1))` became a link annotation with that address. Whoever makes a PDF from a text of someone else passed it on. What a reader of PDF
does with such an address was not tried.

Severity: low to medium. It takes a foreign text, a reader that runs it, and a press.

## Mended

`javascript:`, `vbscript:` and `data:` are no links. Capitals do not matter, and blanks, line ends, controls and signs that are not seen are passed over, as a
reader of addresses does. The words of such a link are drawn as plain text. All other schemes are links, also unknown ones as `doc:`.

The rule stands in one place, `String.linkAddress`, and the run of text that carries an address applies it itself, so no part of a document can go around it:
links, references, addresses in angle brackets, pictures in a link, the buttons and cards of tiles. `LinkAddressTests` holds it, with the address written in
names and numbers too.
