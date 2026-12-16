---
number: 65
title: "MarkdownPDF 1.0 checklist"
state: open
labels: ["before-1.0", "enhancement"]
assignees: []
created: 2026-11-24T10:56:18+01:00
updated: 2026-12-05T17:20:00+01:00
host: https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/65
synced: 2026-11-24T12:19:19+01:00 d58ce781cb86
neutralized: 2
---

## What

The checklist of everything that must be closed or decided before MarkdownPDF 1.0 is tagged. Each line is an issue labelled `before-1.0`.

## Status on 2026-12-16

Read from the issue files. A box is ticked only when the whole acceptance of its issue is met.

25 items: done 5, partly done 13, not started 7 (including the reader fault found on 2026-12-05). On 2026-12-16 the tests of #69, #88 and the charts were run again and passed, except the walk over every written file of #69, which last ran on 2026-12-14; the other verdicts follow the notes in their files.

### Gate

MarkdownPDF goes to 1.0 together with TileDown and MathTypeset. None of the three is released as 1.0 alone: TileDown 1.0 is released only when MathTypeset and MarkdownPDF each have their own 1.0 checklist done. The order of the releases is MathTypeset 1.0, then MarkdownPDF 1.0, then TileDown 1.0.

### First: the oracle

- [x] #66 MarkdownPDF 1.0 oracle: the answer key of every correctness surface, stated before the work (done 2026-12-13: `Docs/oracle.md`)

### Promise

- [x] #67 Public API reviewed and nested under the package name (done 2026-12-13)
- [ ] #86 1.0 is frozen: bug fixes only after the last feature, and the public API is one reviewed file (not started)
- [ ] #82 MarkdownPDF depends on a released MathTypeset 1.0, by version (not started)

### Correctness

- [ ] #68 The reader meets hostile files: a corpus of malformed PDFs with exact expected errors (partly done)
- [x] [The reader recurses without a limit on nested arrays and dictionaries](2026-12-05-the-reader-recurses-without-a-limit-on-nested-arrays-and-dictionaries.md) (done 2026-12-05, closed in its file; this line was out of date)
- [ ] #88 A document with a list nested 33 levels ends the process (partly done: tested to 10000 levels and the limit is in the README; the planted fault is not a test)
- [x] #69 Every written file is verified by the library's own reader (done 2026-12-14, `9839e6f`)
- [ ] #70 Text extraction round trip: what is drawn is what the reader extracts (partly done)
- [ ] #71 A torture test: one adversarial document that uses every feature and every edge at once (not started)
- [ ] #72 Determinism: the same input and version give byte-identical output on every machine (partly done, waits for #71)
- [x] [Bar heights and the positions of line and scatter points have no answer key](2026-12-13-chart-bars-and-points-have-no-answer-key.md) (done 2026-12-13, `3066572`)

### Named limits

- [ ] #73 The disabled tests are restored or become named limits: a rasterizer inside the library (partly done)
- [ ] #74 The PDF/A and PDF/UA conformance tests are restored or become named limits (partly done)
- [ ] #75 Emoji and symbols the face cannot draw: named, with the reason and what the PDF shows instead (partly done)
- [ ] #76 Complex scripts at 1.0: Arabic tiers, Hebrew polish, Chinese and Japanese polish, each shipped or a named limit (not started)
- [ ] #84 The not-verified list shrinks to named limits (partly done)

### Fonts

- [ ] #77 Fonts: licences, coverage and the face builders settled (partly done)

### Speed

- [ ] #78 Performance: measured rows with paired release numbers, and a bound on memory (not started)
- [ ] #79 The Apple counterpart: where the Apple path is better, chosen by a paired release measurement (not started)

### Documentation and release

- [ ] #80 Literate: each correctness-critical algorithm has its reason, its invariant and a worked example in the DocC catalog (not started)
- [ ] #81 Documentation: the DocC catalog and the README cover every public symbol and every option (partly done)
- [ ] #83 Gaps that the TileDown 1.0 work finds in MarkdownPDF (partly done)
- [ ] #85 Platforms, packaging and the release path (partly done)
- [ ] #87 Errata log: every defect found after the 1.0 candidate is recorded (partly done: the log and its check; no candidate yet)

Open issues that are not on this list (#48, #53 and #54, the complex scripts) are to be decided by #76. On 2026-12-05 no decision is written there yet.

## Why

One place to see how far 1.0 is, and to tell a reader what is promised and what is not.

## Oracle first

The checklist is complete when every item above is closed. The reference for "every issue labelled `before-1.0` is on the list" is the set of files in `issues/` that carry the label; a labelled issue that is missing from the list, or a list item whose issue lacks the label, is a defect of this issue. The list is counted once at tagging time and that count is the floor.

Struck on 2026-12-05, because issue files are the only record since 2026-11-27 and nothing is synced with a host tracker: ~~"and `issuesync --check` agrees"~~; ~~"the host's own issue list filtered by that label"~~.

## Acceptance

Every checkbox above is ticked, and every linked issue is closed in its file or has its decision written down.

Struck on 2026-12-05, for the same reason: ~~"and `issuesync --repo . --check` prints nothing and exits 0"~~.

## Not in scope

Work not tied to one of the issues above.
