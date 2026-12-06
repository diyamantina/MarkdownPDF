---
title: "The engine main does not compile for wasm32: the progress tile's largest total overflows a 32-bit Int"
state: open
labels: ["bug"]
created: 2026-12-06
updated: 2026-12-06
---

## What happens

`Sources/MarkdownPDF/TileBlock.swift:48` had `static let largestMax = 1_000_000_000_000` as an `Int`. On WebAssembly (wasm32-unknown-wasip1)
`Int` is 32 bits, so the compiler stops with "integer literal '1000000000000' overflows when stored into 'Int'". The pdf.aleahim.com
playground could not be built against engine main d789f4f. The file is new since the pin 3ab419a, the last one that built.

## Cause

The progress tile counted in `Int`. A second place has the same class at run time: the chart number printer converted any Double below
9.2e18 to `Int`, which traps above about 2.1e9 on wasm32.

## Fix

On branch `fix/wasm32-tile-progress-int` (commit 2346368, not on main): the progress counts are `Int64` on every platform, the chart
number printer is bounded by `Int.max`, and `scripts/check-wasm32.sh` scans the core for a literal above 2147483647 that is not typed
(red on the old `TileBlock.swift`, self-tested, in the pre-push hook) and builds for wasm32 with `--build`.

## Proved and not proved

- Proved natively: the 22 tile tests pass; the literal scan is red on the old code and green on the fix.
- NOT proved: a wasm32 build of the fix. The build runs into the crash in `2026-12-06-the-wasm32-build-crashes-the-compiler-on-a-dependency-manifest.md`
  before it reaches any engine source.
- NOT checked: every other conversion of a Double to `Int` in the engine, by tool (only reviewed by search; the one found is fixed).
