---
title: "The engine has no version constant, so the playground types its version label by hand"
state: open
labels: ["gap"]
created: 2026-12-06
updated: 2026-12-06
---

## What happens

Nothing in `Sources/MarkdownPDF` says which version of the engine a build is. The pdf.aleahim.com playground (the engine compiled for
WebAssembly) shows a version label that a person types in by hand, so the label can say a version the engine is not.

## How to see it

Search the core target for a version value: there is none (MEASURED 2026-12-06, a search of `Sources/MarkdownPDF` for a version constant).

## What is wanted

One public constant in the engine that holds its version, set in one place and read by every consumer (the command line tools and
the playground), with a test that it equals the version in the changelog's newest entry.

## Not done

Everything above. Not built: the owner has not ordered it, only the wasm32 compile fix (see
`2026-12-06-the-engine-main-does-not-compile-for-wasm32.md`).
