---
title: "The CI workflows trust the exit status of swift test"
state: open
labels: ["gap"]
created: 2026-12-13
updated: 2026-12-13
---

`.forgejo/workflows/swift-linux.yml` line 41 and `swift-macos.yml` line 52 run `swift build && swift test`, so a test run that
ends midway with exit status 0 passes there. `scripts/test-suites.sh` checks the record of the run; the workflows should run
it, or check the record the same way. Read in the files, not run: the workflows have not run since 2026-11-25.
