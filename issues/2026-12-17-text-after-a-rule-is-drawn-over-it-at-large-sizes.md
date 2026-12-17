---
title: "Text after a rule is drawn over it at large text sizes"
state: closed
labels: ["bug"]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (reproduced)

`***` between two paragraphs, `mdpdf --font-size 32`: the rule goes through the upper part of the letters of the next line. After a rule the layout
goes 18 points down, whatever the size of the text, and that is the place of the next baseline. At 11 points 9.75 are left above the letters, at
20 points 3, from 24 points on the letters reach the rule.

## Mend

The 18 points belong to a text of 11 points and grow with it. A document at 11 points does not change. Held by `RuleSpacingTests`.
