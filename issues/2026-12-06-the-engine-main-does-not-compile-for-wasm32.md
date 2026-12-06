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

## Correction after a run (2026-12-06)

The first fix of the chart number printer bounded the conversion by `Int.max`. Run under wasmkit it printed `3e+09` where the Mac prints
`3000000000` (a chart whose axis is above 2^31 differed by platform). The conversion is `Int64` now (commit "fix(chart)"), and the same two pages
are byte for byte equal between wasm32 and native; see `Knowledge/wasm32-build.md`.

## Proved and not proved

- Proved natively: the 22 tile tests pass; the literal scan is red on the old code and green on the fix.
- Proved (MEASURED 2026-12-06): the engine at 2346368 builds for wasm32-unknown-wasip1 with the 6.3.3 toolchain and its wasm SDK, "Build complete! (41.92s)",
  built AS A DEPENDENCY of a one-target consumer package (`scripts/check-wasm32.sh --build`), the way the playground builds it. NOT proved: the engine
  as the root package (its docc plugin manifest crashes the compiler, see `2026-12-06-the-wasm32-build-crashes-the-compiler-on-a-dependency-manifest.md`), and
  any run of wasm code (compile only). This build was not repeated on the old code by this repository; the playground's build of d789f4f showed the old error.
- NOT checked: every other conversion of a Double to `Int` in the engine, by tool (only reviewed by search; the one found is fixed).
