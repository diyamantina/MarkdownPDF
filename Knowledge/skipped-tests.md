# A test that returns early is counted as passed

MEASURED: until 2026-12-13 some twenty tests began with a `guard` that returned when a macOS font was missing. Swift
Testing reports such a test as passed, so a machine without the fonts showed green for text shaping, CFF embedding and
vertical text it never checked.

- A missing prerequisite is a trait (`.enabled(if:, "reason")`), which the run prints as skipped with the reason.
- The body reads the prerequisite with a call that throws, so a test that lacks the trait fails.
- macOS system fonts are named in `SystemFont` only; `SystemFontTests` holds that.
- MEASURED: with the Arial path pointed at a missing file, the run printed eight skips with that reason.
