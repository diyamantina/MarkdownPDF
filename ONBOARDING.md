# Onboarding (2026-12-07)

## Purpose

A Swift library that turns Markdown into PDF. Start with `README.md`, `CONTRIBUTING.md`, `Docs/NOT-VERIFIED.md` and `Knowledge/`.

## State

- Last release: `0.20.0` (tag on `5d5d183`, with a release page). Nothing is listed under "Unreleased" in `CHANGELOG.md`.
- 36 issue files in `issues/` say `state: open` (plus the one added with this change). The files are the only tracker. Issue 48 was left open on purpose.
- The Markdown parser is the `ExtendedMarkdown` package (branch `main`); `Package.resolved` is not tracked, so a fresh resolve takes its newest commit.

## Branches

The host has `main` only. The old unmerged branches were deleted on 2026-12-07 on the owner's order, 19 of them with changes that were not on `main` and no backup.

## Not checked

No test has run on Linux and Windows was not built for 0.20.0; see `Docs/NOT-VERIFIED.md` and `Knowledge/linux-cross-build.md`.

## Next steps

- The reader now lives in the `ExtendedMarkdown` package; further moves continue there.
- 1.0 comes together with MathTypeset and TileDown, after MathTypeset's layout engine.

## Waiting on the owner

Nothing specific, beyond the 1.0 plan.

## Build, test, publish

```sh
git config core.hooksPath .githooks
swift build
scripts/test-suites.sh smoke   # what the push gate runs
scripts/check-heavy.sh         # the full run, needed for a release
```

Page appearance and PDF/A and PDF/UA conformance are not verified by the tests. Releases and the Homebrew tap need the owner's yes.
