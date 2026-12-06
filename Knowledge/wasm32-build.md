# Building the engine for WebAssembly (wasm32)

Marks: MEASURED (a run on the Studio, 2026-12-06, the log named), DOCUMENTED, UNVERIFIED.

## Int is 32 bits on wasm32

- MEASURED: the progress tile's `static let largestMax = 1_000_000_000_000` stored in an `Int` stopped the build for `wasm32-unknown-wasip1` with
  "integer literal overflows when stored into 'Int'" (seen in the playground build of engine main d789f4f). The counts are `Int64` now
  (`Sources/MarkdownPDF/TileBlock.swift`, test `progressCountsAre64Bits` in `Tests/MarkdownPDFTests/TileBlockTests.swift`).
- MEASURED: `scripts/check-wasm32.sh` (the literal scan) exits 1 on the old `TileBlock.swift`, naming line 48, and 0 on the fix.
- UNVERIFIED: every other place a large `Double` is converted to `Int` at run time. One was found and bounded
  (`formatChartNumber`, `MarkdownPDFRenderer.swift`); the rest is by review of a search, not by a tool.

## Building the engine as the root package crashes the 6.3.3 compiler on this Mac

- MEASURED: `swift build --swift-sdk swift-6.3.3-RELEASE_wasm` in the engine's own folder ends with signal 11 of `swift-frontend` while it
  compiles the host-side manifest of `swift-docc-symbolkit` (`Package@swift-5.5.swift`) and, in another run, of `swift-docc-plugin`, against
  Xcode's MacOSX27.2.sdk. Three runs, the same crash site; load 7 to 11 and 67 percent free memory, so not pressure.
  Logs: `wasm-build-213952.log`, `wasm-build3-214224.log` in the scratch folder of that day.
- MEASURED: the playground's `Package.resolved` has no docc entry (0), the engine's has swift-docc-plugin 1.5.0 and swift-docc-symbolkit 1.0.0.
  As a dependency the engine's plugin dependencies are not resolved; as the root they are.
- MEASURED: a manifest cache warmed by another compiler (Xcode's 6.4.2) did not change the result (third run, a copy of that cache).
- So the wasm32 proof is a build of the engine AS A DEPENDENCY of a one-target consumer package, as the playground consumes it:
  `bash scripts/check-wasm32.sh --build` (set `SWIFT` to the 6.3.3 toolchain's `swift`, `WASM_SDK`, `SCRATCH`; the toolchain directory first on
  `PATH`). MEASURED: that build of branch `fix/wasm32-tile-progress-int` at 2346368 passed, "Build complete! (41.92s)", compiling the
  `MarkdownPDF`, `MathTypeset` and `ExtendedMarkdownCore` modules for `wasm32-unknown-wasip1` (object files 18 MB for the engine module). It is the proof for the
  engine as a dependency, not as the root package, and it compiles only; no wasm test was run (there is no wasm runtime in the gate).
