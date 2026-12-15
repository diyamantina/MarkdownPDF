---
title: "The Linux build fails: one expression in MermaidDiagram.swift takes too long to type-check"
state: open
labels: ["bug"]
created: 2026-12-15
updated: 2026-12-15
---

Reproduced by the Linux build of a package that depends on revision 8fe2b72: `swift build` stops at
`Sources/MarkdownPDF/MermaidDiagram.swift:176:28` with "the compiler is unable to type-check this expression in
reasonable time". The same build passes on macOS. No commit after 8fe2b72 up to 709b784 changes the file.

Wanted: the library builds on Linux, for example by giving the parts of the expression their own typed constants.
Severity: high for dependents, which cannot be built on Linux at all. Not checked: whether a build of this repository
alone on Linux fails the same way.
