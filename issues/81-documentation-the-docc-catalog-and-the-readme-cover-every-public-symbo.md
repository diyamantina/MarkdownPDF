---
number: 81
title: "Documentation: the DocC catalog and the README cover every public symbol and every option"
state: open
labels: ["before-1.0", "enhancement"]
assignees: []
created: 2026-11-24T11:36:12+01:00
updated: 2026-11-24T13:33:28+01:00
host: https://codeberg.org/MarkdownPDFHQ/MarkdownPDF/issues/81
synced: 2026-11-24T13:33:28+01:00 5e9e76fc6aff
neutralized: 2
---

## What

Every public symbol has a documentation comment; the catalog has an article for each product, a page for every option with its default, the error list with each error's cause, the supported Markdown with each construct, and the limits. The README matches the catalog and the CHANGELOG.

## Why

A 1.0 library is used from its documentation.

## Oracle first

The reference is the compiler's symbol list compared with the documented symbols; the options list compared with the options type.

## Acceptance

A check fails on an undocumented public symbol or option, the catalog builds without warnings, and the README claims match tests.

## Comments

### Mihaela, 2026-11-24T13:33:28+01:00

Correction after reading the code on 2026-11-24. The documentation target does not depend on the library target and the workflow builds only that target, so it sees no public symbol: a check that fails on an undocumented public symbol needs the catalogue wired to the library first. README contradictions to fix here: one line says only DejaVu is bundled while another lists three font sets; lines near the top ask for help with colour emoji and cite an old epic; and it claims the same geometry on iOS while another line says iOS support is not claimed. The README has no install section and no package line.

### 2026-12-05

Read at `1713f94`: the README contradictions above are still there. Also, the landing page of the documentation catalogue still says `cd Packages` and `swift run markdownpdf`, and this repository has neither.

### 2026-12-14

Fixed: the README contradictions (colour emoji, bundled fonts, iOS, install line) and the commands on the documentation
start page. Still open: `cd Packages` and `swift run` in `ResumeTemplate.md`, `Rules/Verification.md` and
`Rules/Documentation.md`; old issue numbers further down the README; the undocumented-symbol check and the rest.

Later: `scripts/check-documented.swift` counts, from the compiler's symbol list, the public symbols with no comment: 355 of
559 at its first run. Not yet in a hook. The `cd Packages` commands are gone.

2026-12-14: errors, page sizes, palettes, code themes and element styles documented; 248 of 559 left.

Resume types documented the same day.

Render options documented the same day.

Reader, colours, results and renderers documented the same day. The checker no longer counts `extension` blocks of
another module's type. Every public symbol of the libraries has a comment; the rest of this issue stays open.

The check runs in the pre-push gate (`scripts/check-documented.sh`, with planted cases). DocC build of the catalogue the
same day: it succeeds with 38 warnings, links from LongDocuments.md to symbols of `MarkdownPDF` that do not resolve because
the catalogue's target does not depend on the library.

The DocC warnings were removed the same day (names of other targets written as code, not links): all five targets build
with none. Still open: the catalogue's pages and the doc comments are two separate archives, and there is no page for
each option.
