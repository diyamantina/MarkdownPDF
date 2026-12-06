---
title: Twenty branches hold commits that are not on main
state: open
labels: [task]
created: 2026-12-06
updated: 2026-12-06
---

Measured against main 951abeb on 2026-12-06. Their code was not read, so whether they hold usable work is not known. A file counted as not on main may only have been renamed since.

| Branch | Own commits | Files changed | Of those, not at that path on main |
|---|---|---|---|
| `wip/whole-set-coverage` | 1 | 5 | 0 |
| `emoji-colr` | 1 | 13 | 0 |
| `refactor/21-typed-content-streams` | 9 | 12 | 10 |
| `refactor/19-page-resource-registry` | 2 | 8 | 6 |
| `docs/docc-catalog-migration` | 2 | 79 | 75 |
| `docs/101-source-code-typesetting-research` | 3 | 3 | 2 |
| `chore/vendor-references-137` | 2 | 21 | 20 |
| `feat/128-pdfa-validation-profile` | 2 | 12 | 11 |
| `feat/font-format-detection-138` | 1 | 5 | 4 |
| `feat/inline-math-boxes-166` | 3 | 3 | 3 |
| `feat/67-tounicode-cmaps` | 3 | 6 | 4 |
| `feat/66-glyph-mapping-widths` | 2 | 8 | 6 |
| `feat/68-cid-text-writer-witnesses` | 3 | 13 | 12 |
| `feat/53-table-measurement` | 4 | 5 | 3 |
| `fix/119-crazy-markdown-fixtures` | 2 | 4 | 3 |
| `fix/120-portable-syntax-coloring` | 3 | 16 | 14 |
| `fix/122-cjk-diacritics` | 8 | 10 | 9 |
| `fix/135-source-code-layout` | 3 | 2 | 1 |
| `fix/embedded-cid-width-scaling` | 3 | 6 | 4 |
| `test/showcase-fixture-gallery` | 3 | 14 | 11 |

Next: read them in groups (fonts, layout, code colouring, documents), start with `wip/whole-set-coverage` and `fix/embedded-cid-width-scaling`, land what is still wanted, then delete. Nothing is deleted before that.
