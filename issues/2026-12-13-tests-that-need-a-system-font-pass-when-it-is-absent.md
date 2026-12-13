---
title: "Tests that need a system font pass when the font is absent"
state: open
labels: ["bug"]
created: 2026-12-13
updated: 2026-12-13
---

## What happens

Tests that read a macOS system font return early when the file is not there, and are counted as passed with nothing
checked. On Linux none of these paths exists. A test that cannot run has to be reported as skipped with its reason.

## Where

- `CFFRenderIntegrationTests`: six early returns (Hiragino Sans GB, STIXGeneral).
- `HebrewShaperTests`: five (Arial).
- `VerticalTextBlockTests`: five (Hiragino Sans GB, Arial).
- `VerticalTextShaperTests`: two (Hiragino Sans GB).
- `ArabicRenderIntegrationTests`, the Hebrew paragraph: one (Arial).
- `FixtureTests`, the large WWDC fixture: one, when its opt-in variable is not set.

## How to see it

Read the `guard ... return` lines at the start of those tests. On a Mac with the fonts they run; point one path at a
file that does not exist and the test still passes.

## Acceptance

Each such test carries a trait that reports it skipped with the reason, and no test body returns early for a missing
prerequisite.

## Oracle first

The reference is the list of prerequisites per test. Planted fault: a font path that does not exist must show as
skipped, never as passed.
