---
title: "Nested lists and quotes overflow the default 64 KiB wasm stack: Layout.render has a very large frame"
state: open
labels: ["gap", "wasm32"]
created: 2026-12-06
updated: 2026-12-06
---

## What happens

On wasm32 a module linked with the default stack (64 KiB) traps or hangs on a list inside a list, a quote inside a list, a list inside a quote
(traps: "out of bounds memory access") and on a quote inside a quote (hangs). The pdf.aleahim.com playground page with one nested list traps the
whole document. Native builds have an 8 MiB main stack and never show it.

## How to see it

`STACK_BYTES=65536 bash scripts/check-wasm32.sh --build` then `bash scripts/check-wasm32.sh --run` (set `SWIFT`, `WASM_SDK`, `SCRATCH`, `WASMKIT`):
MEASURED 2026-12-06, seven of the eight inputs fail. With the default 4 MiB all eight pass. Sizes: 256 KiB fails the 16 deep ones; 1 MiB and up pass.

## What is wanted

The engine renders nested containers within a small stack, so a program needs no linker flag: shrink the frame of `Layout.render` (the one large
function every container recurses through), or recurse through smaller functions. The measure to beat: the size at which `--run` still passes
(between 256 KiB and 1 MiB today; the frame per nesting level is not derivable, the failure is not linear). Until then the flag is the fix, and the gate
(`--run`) keeps it from coming back unseen.

## Not done

The frame reduction itself: not today. Done: the gate, the measured sizes, the note in `Knowledge/wasm32-build.md`.
