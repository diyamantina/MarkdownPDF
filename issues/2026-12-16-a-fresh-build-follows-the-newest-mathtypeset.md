---
title: "A fresh build follows the newest MathTypeset: main can break without a commit here"
state: open
labels: ["before-1.0", "decision"]
created: 2026-12-16
updated: 2026-12-16
---

## What happens

`Package.swift` names MathTypeset by `branch: "main"` and `Package.resolved` is ignored. A fresh clone takes the newest commit of that
branch. When MathTypeset changes a size or a name, a build or a test here can fail although nothing changed here. MEASURED on 2026-12-16:
four tests failed as soon as the styles of TeX were used (`Knowledge/mathtypeset-dependency.md`), so both repositories had to land directly
one after the other.

## On purpose or a gap

For a library, not tracking `Package.resolved` is usual: whoever uses the library resolves the versions, and its file is not read. The branch
is the gap. A package that is used by version cannot depend on a branch, so this blocks a 1.0 that others can name by version.

## Recommendation

1. Now: track `Package.resolved`, so that a clone and the gate build what was tested. It changes nothing for users of the library.
2. With the 1.0 of MathTypeset: name it by version (`from: "1.0.0"`) in place of the branch, and the other packages named by branch too.

## Acceptance

A fresh clone of an older commit builds and passes its tests after MathTypeset has moved on.

## Where it stands (2026-12-16)

The first part is done: `Package.resolved` is tracked. MarkdownPDFCli had the same gap and tracks its file too. MathTypeset and
ExtendedMarkdown name no package by branch, so they need nothing. Open until MathTypeset has its 1.0: the dependency by version.
