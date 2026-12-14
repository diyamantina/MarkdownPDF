#!/usr/bin/env bash
# The heavy run: every gate of the pre-push hook and every test suite, the heavy ones included. A release, a tag, a series of
# landings or a "verified" claim names a passing run of this script at the exact commit. On a green run at a clean HEAD it
# writes the heavy-pass record (see scripts/test-suites.sh). Takes about 12 minutes serially on a loaded machine, and
# about 15 more for the walk over every file the tests render.

set -euo pipefail

ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
cd "$ROOT"

# Git exports these to a hook; SwiftPM's own git calls must not see them.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_COMMON_DIR

bash scripts/check-style.sh
bash scripts/check-namespacing.sh
bash scripts/check-wasm32.sh --self-test
bash scripts/check-wasm32.sh
# The real wasm32 build runs when the toolchain and the wasm SDK are named (SWIFT, WASM_SDK, SCRATCH; see scripts/check-wasm32.sh); a run without
# them says so and is not a wasm32 proof.
if [ -n "${WASM_SDK:-}" ]; then
    bash scripts/check-wasm32.sh --build
else
    echo "check-heavy: WASM_SDK not set, the wasm32 build did not run (the literal scan did)" >&2
fi
bash scripts/check-warnings.sh --self-test
bash scripts/test-test-suites.sh
swiftformat . --config .swiftformat --lint
swiftlint --config .swiftlint.yml --strict
swift build
# A clean build of the package and its tests in a scratch folder: a cached build prints no warning, so only a build from scratch can
# say there is none (a warning in Sources/ or Tests/ is a finding, issue 89).
bash scripts/check-warnings.sh --build
bash scripts/test-suites.sh heavy
# Every file the tests render, checked from its bytes (issue 69). A second build and a second run of the tests.
bash scripts/check-written-files.sh
