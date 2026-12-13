---
title: "A test run that ends midway passes the gate"
state: closed
labels: ["bug"]
created: 2026-12-13
updated: 2026-12-13
---

## What happens

`swift test` can exit 0 when its test process ends in the middle of a run. `scripts/test-suites.sh`, which the pre-push hook
and the heavy run use, took that exit status as the proof.

## What was done

`scripts/test-suites.sh` now reads the record the test processes write (`--event-stream-output-path`): with `testdone` when
`TESTDONE` or `PATH` names it, else by checking that every run that started also ended. `scripts/test-test-suites.sh` plants
a run with no end behind an exit status of 0, which must fail.

Severity: high, a failed run could be recorded as passed. Not checked: a test process made to die for real, and the
continuous integration workflows, which call `swift test` themselves.
