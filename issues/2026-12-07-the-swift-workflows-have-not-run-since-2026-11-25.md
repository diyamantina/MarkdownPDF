---
title: "The Swift workflows for macOS, Linux and WebAssembly have not run since 2026-11-25"
state: open
labels: ["bug"]
created: 2026-12-07
updated: 2026-12-07
---

## What happens

MEASURED 2026-12-07, from the host's list of workflow runs: the newest runs of "Swift (macOS)", "Swift (Linux)", "Swift (WASM)", "DocC build" and
"rules" are dated 2026-11-25 and all failed. "Style and namespacing" has run since, with success on 5d5d183.

## Why it matters

The README said CI built macOS, Linux and WebAssembly on every push. No Linux test run exists for 0.20.0, and the README badges show the old runs.

## Open

UNVERIFIED: why they stopped and why the last ones failed (the logs were not read). Deciding whether to repair the workflows or remove them and their
badges.
