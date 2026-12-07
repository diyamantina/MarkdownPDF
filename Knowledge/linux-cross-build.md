# Building for Linux from the Mac

Marks: MEASURED (a run on the Studio, 2026-12-07), UNVERIFIED.

- MEASURED: with toolchain 6.3.3 and `swift-6.3.3-RELEASE_static-linux-0.1.0`, `swift build --swift-sdk ...` in the engine's own folder fails before any
  engine source is compiled: the host-side manifest of `swift-docc-plugin` or `swift-docc-symbolkit` crashes the compiler ("unknown argument:
  -target-arch-variant"), the same crash as for WebAssembly (`wasm32-build.md`). `--build-tests` fails the same way, so the test target cannot be
  built for Linux this way.
- MEASURED: the engine built as a dependency of a one-target package (the consumer package `scripts/check-wasm32.sh --build` writes, copied)
  compiles in release: an `x86_64-swift-linux-musl` statically linked executable.
- UNVERIFIED: that this executable runs, that any test passes on Linux, and a build against glibc. The Mac has no Linux host or container.
