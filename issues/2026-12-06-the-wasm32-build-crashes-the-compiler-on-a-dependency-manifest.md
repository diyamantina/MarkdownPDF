---
title: "The wasm32 build of the engine crashes the Swift 6.3.3 compiler on a dependency's manifest, before any engine source"
state: open
labels: ["bug"]
created: 2026-12-06
updated: 2026-12-16
---

## What happens

MEASURED 2026-12-06 on the Studio: `swift build --swift-sdk swift-6.3.3-RELEASE_wasm -c release --target MarkdownPDF` in this repository, with
the full path of the 6.3.3 toolchain's `swift`, ends with signal 11 of `swift-frontend` while it compiles the manifest of the dependency
`swift-docc-symbolkit` (`Package@swift-5.5.swift`, a host build for arm64-apple-macosx14.0 against Xcode's MacOSX27.2.sdk). The stack says
"While emitting IR SIL function @main, lowering reference to ObjC method ProcessInfo.environment getter, using clang to expand signature",
and the output has many "unknown argument: -target-arch-variant" lines. No engine source was compiled. The same crash happened twice, at the
same frames (the second run was a rerun with a full log). Memory was not the cause (67 percent free, no throttled pages, load 7).

## Why it matters

The engine's `Package.swift` lists `swift-docc-plugin`, so any build of the engine, also one for wasm32, has to evaluate the manifests of
the plugin and its dependencies on the host. A host-side crash there blocks the wasm32 check of the gate (`scripts/check-wasm32.sh --build`)
on this machine, so the compile proof of the fix for the issue `2026-12-06-the-engine-main-does-not-compile-for-wasm32.md` is open.

## Open

Why the playground's build got past it: MEASURED, its `Package.resolved` has no docc entry (0) and the engine's has two; as a dependency the engine's plugin
dependencies are not resolved. A manifest cache warmed by Xcode's compiler made no difference (third run). The gate builds the engine as a dependency of a
one-target consumer package (`scripts/check-wasm32.sh --build`), and that build passed. Still open: the compiler crash itself (toolchain 6.3.3 with the
MacOSX27.2 SDK, a report for the toolchain), and a wasm32 build of the engine as the root package.

## Also the static Linux SDK (2026-12-07)

MEASURED: the root package build with `swift-6.3.3-RELEASE_static-linux-0.1.0` fails the same way, so the Linux test target cannot be built on this
Mac. The engine as a dependency compiles (`Knowledge/linux-cross-build.md`). No test has run on Linux for 0.20.0.

## The crash goes away with the older macOS SDK (2026-12-16)

MEASURED: with `SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk` the 6.3.3 compiler reads the manifests without the crash. The
test target still cannot be built for Linux here: the static Linux SDK has no `Testing` module. Not tried: the wasm32 build with that SDK.
