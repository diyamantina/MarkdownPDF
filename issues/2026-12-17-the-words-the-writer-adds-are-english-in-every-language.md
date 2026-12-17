---
title: "The words the writer adds are English in a document of any language"
state: closed
labels: [enhancement, accessibility]
created: 2026-12-17
updated: 2026-12-17
---

## What happens (read in the code)

A document can name its language (`taggedPDF`), and a reader then speaks it with that voice. The words that the library adds itself stay
English. A Croatian voice reads "not done" by Croatian rules.

| Where | Words |
|---|---|
| label of a task, tagged | `done`, `not done` |
| placeholder on the page | `[Image: …]`, `[Remote image: …]` |
| heading on the page | `Footnotes` |
| outline and cover, tagged | `Cover`, `Cover of … by …` |
| figures, tagged | `Mermaid diagram`, `Pie chart`, `Doughnut chart`, `Bar chart`, `Line chart`, `Scatter chart`, `Flow`, `… to …` in a flow, `Progress` |

The titles of the contents and of the index can be set already (`TableOfContents.title`, `Index.title`).

## Expected

WCAG 2.2, 3.1.2 (Language of Parts): the language of each passage can be determined. Either the words are in the language of the document, or
the parts that are not say so.

## Proposal

- `MarkdownPDF.Render.Options.Words`: one field for each word, English by default, so that no page changes. The two sentences (`Cover of … by
  …` and `… to …`) become parts that need no grammar, for instance `Cover: title, author`, or are functions of their values.
- No built-in translations at first: who writes the document gives the words. A table for known languages can follow.
- A test that renders each of the cases with words that hold a mark and finds no English word in the structure, the outline and the page.
- Then `mdpdf` (a key `words` in the manifest) and TileDown (it knows the language of each page, `PDFMetadata.language`). Each needs its own
  issue once the option stands.

The spoken form of a formula, which MathTypeset makes, has names in it as well: `frac(…)`, `sqrt(…)`, `matrix(…)`, `boxed(…)`. They are a
notation more than English, and a matter of that package.

Severity: medium. It is heard in every tagged document that is not in English and has a task, a chart or a cover. `Footnotes` is also seen.

## Done 2026-12-17

`MarkdownPDF.Render.Options.Words` holds all 29 words and sentences, more than the table above: the footer `Page … of …`, the count of a
progress tile, the title of a callout, the titles of the contents and the index, and the default colophon add words too. Without words of one's
own the language of the document chooses, a region falls back to its language, and a language without words gets the English ones. Sentences are
patterns with named places. `WordsTests` marks every field, reads the files back and finds each mark and no other word.

**The Croatian wording is a draft.** It waits for a reader of the language and may change after this lands.

English on purpose: the notes for the author that stand in place of a chart, a diagram or a tile that cannot be drawn (`Unsupported chart: …`).
Left for their own steps: a key for `mdpdf`, and the title of a callout on a web page of TileDown, which is "Note" in every language.
