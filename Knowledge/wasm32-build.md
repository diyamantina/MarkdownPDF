# Building the engine for WebAssembly (wasm32)

Marks: MEASURED (a run on the Studio, 2026-12-06, the log named), DOCUMENTED, UNVERIFIED.

## Int is 32 bits on wasm32

- MEASURED: the progress tile's `static let largestMax = 1_000_000_000_000` stored in an `Int` stopped the build for `wasm32-unknown-wasip1` with
  "integer literal overflows when stored into 'Int'" (seen in the playground build of engine main d789f4f). The counts are `Int64` now
  (`Sources/MarkdownPDF/TileBlock.swift`, test `progressCountsAre64Bits` in `Tests/MarkdownPDFTests/TileBlockTests.swift`).
- MEASURED: `scripts/check-wasm32.sh` (the literal scan) exits 1 on the old `TileBlock.swift`, naming line 48, and 0 on the fix.
- MEASURED: the chart axis printer `formatChartNumber` (`MarkdownPDF.Render.Engine.swift`) converts a whole `Double` to text through `Int64`. A first fix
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

## The wasm stack is 64 KiB unless it is linked larger, and a nested container needs more

- MEASURED (wasmkit 0.1.6, engine 5fecad2, default options): a module linked with the default stack traps ("out of bounds memory access", or
  "out of bounds table access") on a list inside a list, a quote inside a list, a list inside a quote, and the plain page that holds a nested list; a
  quote inside a quote hangs (killed after 40 s). Single level lists, quotes, tables, code, links and inline math render. The trap is first seen
  where corrupted memory is touched (`swift_isUniquelyReferenced` under the line breaker), not in the code that overflows.
- MEASURED: the linker default is 64 KiB, not 1 MiB (an assumption first written down and found wrong by `check-wasm32.sh --run` passing at 1 MiB).
  Eight inputs (list in list, quote in list, list in quote, quote in quote, list and quote 16 deep, the plain page, a chart of 3e9 to 5e9):
  64 KiB fails seven; 256 KiB fails the two 16 deep ones; 1, 2, 4, 8 and 16 MiB pass all eight. Sizes between 256 KiB and 1 MiB were not tried.
  Depth 16 is the engine's `maximumContainerDepth`; deeper containers are cut by that guard.
- MEASURED: the frame per nesting level cannot be derived from these runs: 64 KiB fails at nesting 1 to 2 and 256 KiB passes nesting 8 and fails 16, which
  is not linear. UNVERIFIED mechanism: `Layout.render` is one very large function; each container adds its frame (native stacks are 8 MiB, so it never shows).
- The fix for a program is a linker flag, `-Xlinker -z -Xlinker stack-size=4194304`, on its own `swift build`: a package cannot set one for its
  consumers (`unsafeFlags` is refused for dependencies). `scripts/check-wasm32.sh --build` passes it (default 4 MiB, four times the smallest size measured
  to pass) and `--run` renders the inputs under wasmkit. Negative control with the eight inputs of that day: `STACK_BYTES=65536` made seven of the eight fail.
- MEASURED (2026-12-07, release commit of 0.20.0 on top of 02543a2, toolchain and SDK 6.3.3, wasmkit of that toolchain): `--run` with 4 MiB passes all
  13 checks (9 inputs, 2 runs with no preopened directory, the Twemoji face present, and absent when the file is removed). `STACK_BYTES=65536` for both
  `--build` and `--run` makes 12 of the 13 fail, each with "Trap: out of bounds memory access"; only the list inside a quote still renders.
- MEASURED: a playground module linked with 16 MiB (`mdpdf.wasm`, engine 5fecad2) was byte-identical (cmp 0) to the native build of the same
  program on 17 inputs, nested ones included. NOT tested: a browser (its JS glue, memory growth for a larger stack).
- The proper fix is a smaller `Layout.render` frame: issue `2026-12-06-layout-render-needs-a-large-stack-for-nested-containers.md`, open.

## Running under wasmkit: the folder preopened must be an ancestor of the module

- MEASURED: `wasmkit run --dir <folder> module.wasm` traps ("unreachable" in `Foundation.Bundle.main`, called by the engine's bundled font lookup) when
  `<folder>` is the folder of the module itself or an unrelated one; it runs when `<folder>` is a parent (or higher) of the module's folder. The live
  July module ran in every setup tried, because it was run from a parent. The runner `wasmrun` of Workbench defaults to the parent.

## On WASI the engine does not touch Bundle.main: a browser page preopens no directory

- MEASURED (Playwright, headless Chromium, the real page `web/index.html` with its own WASI of three file descriptors, no environment and no preopened
  directory): the module built from engine 5fecad2 traps at start on every document ("engine error: unreachable"), the same function as under
  wasmkit with `--dir` set to the module's own folder. The July module (engine 0.5.0) renders in the same page. Cause by code reading and by the
  trace: `BundledFonts.resourceBundle` called `Bundle.main.bundleURL` (and `Bundle.module`), and Foundation's `Bundle.main` traps on WASI unless
  a directory that is an ancestor of the module is preopened.
- Fix: `#if os(WASI)` only. The resource folder is looked for beside the module by the absolute path in `CommandLine.arguments[0]`, with
  `Bundle(url:)`; with no absolute path (a browser passes `mdpdf`) there is none, the bundled DejaVu, Latin Modern Math and Twemoji are not
  available and the engine takes the path it takes when an installation omits the resources. Native behaviour is unchanged: MEASURED, the native
  playground PDFs of three documents are byte-identical before and after (cmp 0), and the native suite passes (1062 tests in 133 suites, 10 in 1).
- MEASURED after the fix: the probe runs under wasmkit with no `--dir`, with an ancestor and with its own folder (exit 0 each), and the playground
  program (own build, 4 MiB stack) in the real page gives PDFs byte-identical to the native build for the plain page, list in list, quote in quote,
  a list 16 deep, and a progress tile of 10^12 with a chart of 3e9 to 5e9.
- What the browser lost with that fix: a line with Cyrillic, Hebrew and emoji (`markdownpdf-playground/tests/browser/cases/glyphs.md`) gives a PDF
  of 218,256 bytes in the page against 463,172 natively; the reader finds the same text in both, and the native PDF has one more font, Twemoji (the
  colour emoji face). How the emoji were drawn instead was NOT looked at (no picture was read). The July module, in the page and natively,
  refuses this line (`missingGlyph("\u{041F}")`, no PDF). The loss was a silent fallback that no test compared against the native build:
  corrected by the next section.

## On WASI `Bundle(url:)` is nil for a readable resource folder: the fonts are read by URL

- MEASURED (a wasm32 probe under wasmkit with `--dir` set to a real folder holding the module and `MarkdownPDF_MarkdownPDF.resources/Fonts` with the six
  font files; `argv[0]` absolute): `FileManager.fileExists` on the resource folder is true, `contentsOfDirectory` lists `Fonts` and the six files,
  `Data(contentsOf:)` reads `DejaVuSans.ttf` (757,076 bytes), and `Bundle(url:)` of the same folder is nil. The engine's first WASI lookup used
  `Bundle(url:)`, so it never had a bundle and drew every document without the bundled fonts, with no error.
- Probe source (Foundation only, run as `wasmkit run --dir <folder> <folder>/Probe.wasm`): print `CommandLine.arguments`; take
  `URL(fileURLWithPath: arguments[0]).deletingLastPathComponent()` plus `MarkdownPDF_MarkdownPDF.resources`; print `FileManager.default.fileExists`,
  `contentsOfDirectory` of the folder and of its `Fonts`, `Data(contentsOf: Fonts/DejaVuSans.ttf).count` and whether `Bundle(url: folder)` is nil.
- Fix (`Sources/MarkdownPDF/BundledFonts.swift`, `BundledFonts.Location.swift`): on WASI the font files are read from `<module folder>/MarkdownPDF_MarkdownPDF.resources/Fonts`
  by URL (`Location.folder`); every other platform keeps the bundle path (`Location.bundle`). MEASURED: the native playground PDFs of eight documents
  (plain, nested list, nested quote, 16 deep list, tile and chart above 2^31, the glyph line, Cyrillic/Hebrew/math without emoji, emoji) are byte-identical before and
  after (cmp 0); the wasm32 module of the same program run under wasmkit with the real folder gives PDFs byte-identical to the native build for the three font
  documents (463,172, 1,171,100 and 493,370 bytes).
- A missing font is not silent in the test: `scripts/check-wasm32.sh --run` checks that the glyph line comes out with the Twemoji face (its name is in
  the PDF) and, as the control, that the same module with only `Twemoji.ttf` removed from its folder comes out without it; the old module (engine 101b931) gives
  no Twemoji face with the folder present (negative control: 0 matches against 2). The visible fallback of the engine for an absent font file is its base-font path
  (the colour face is simply not in the PDF), as for any installation that omits the resources; a host that wants to say so (the playground page does, in its
  status line) must check what it supplied. The pure lookup is tested on the host (`BundledFontsLocationTests`).
