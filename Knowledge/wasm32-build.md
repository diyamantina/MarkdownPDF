# Building the engine for WebAssembly (wasm32)

Marks: MEASURED (a run on the Studio, 2026-12-06, the log named), DOCUMENTED, UNVERIFIED.

## Int is 32 bits on wasm32

- MEASURED: the progress tile's `static let largestMax = 1_000_000_000_000` stored in an `Int` stopped the build for `wasm32-unknown-wasip1` with
  "integer literal overflows when stored into 'Int'" (seen in the playground build of engine main d789f4f). The counts are `Int64` now
  (`Sources/MarkdownPDF/TileBlock.swift`, test `progressCountsAre64Bits` in `Tests/MarkdownPDFTests/TileBlockTests.swift`).
- MEASURED: `scripts/check-wasm32.sh` (the literal scan) exits 1 on the old `TileBlock.swift`, naming line 48, and 0 on the fix.
- MEASURED: the chart axis printer `formatChartNumber` (`MarkdownPDFRenderer.swift`) converts a whole `Double` to text through `Int64`. A first fix
  bounded it by `Int.max`: no trap on wasm32, but a label of 3000000000 printed as `3e+09` there and as `3000000000` on the Mac, so the same chart
  differed by platform. Found only by running the module (below). Test `ChartNumberFormatTests` holds the text; it is green for the old code too on a
  64-bit machine (`Int` is `Int64` there), so only the run under wasmkit tells them apart.
- UNVERIFIED: every other place a `Double` or a 32-bit unsigned value is converted to `Int`. The list is in
  `issues/2026-12-06-numbers-read-from-a-file-are-converted-with-int-and-trap-on-wasm32.md`; found by search, not by a run.

## Running the module: the runner and what it proved

- MEASURED: `wasmkit` (it ships in the Swift 6.3.3 toolchain, `usr/bin/wasmkit`) runs the compiled probe: `wasmkit run --dir <folder> x.wasm < in.md > out.pdf`.
  Without `--dir` the module traps at start ("Trap: unreachable" inside Foundation's `Bundle.main`, called from `BundledFonts.resourceBundle`):
  under WASI `Bundle.main` needs one preopened directory. That is a setting of the runner, not of the engine. The probe is a one-target consumer package
  that reads Markdown on standard input and writes a PDF to standard output.
- MEASURED (2026-12-06, engine 92194c8, toolchain 6.3.3 for wasm32, Xcode's 6.4.2 for the native build of the same source): a page with a progress tile
  of 999999999999 of 1000000000000 and a line chart of 3000000000, 4000000000 and 5000000000 (5948 bytes), and a page with a tile of 37 of 120 and a chart of
  3, 4 and 5 (5314 bytes), each rendered natively and by the wasm module under wasmkit: `cmp` exit 0 for both, the PDFs are byte for byte equal.
  The native render of each input is equal to itself on a second run (no date or id in the bytes).
- MEASURED, the negative control: with the original `Int(value.rounded())` restored in a scratch copy of the engine, the big page traps under wasmkit
  in `formatChartNumber` (exit 1, no output) and the small page is still equal. With the `Int.max` bound the big page differed (5874 against 5948 bytes,
  first difference at byte 538, the axis labels and the geometry that follows them).
- NOT proved: pages other than these two; any other feature of the engine under wasm32 (fonts that need the bundled resources, images, the Mermaid and
  other chart types, the structure tree); the performance; the engine as the root package (the docc plugin manifest crash above).
- The runner is an interim: a Swift runner of WASI modules in the own tools repository is requested.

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
