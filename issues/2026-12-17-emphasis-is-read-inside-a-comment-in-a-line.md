---
title: "Emphasis is read inside an HTML comment that stands in a line"
state: closed
labels: [bug]
created: 2026-12-17
updated: 2026-12-17
---

## What happens

A comment that stands in a line of text is drawn with its marks, unless the option to leave comments out is on. Its inside is read as Markdown all the same,
so two underlines in it become emphasis and are lost:

```markdown
- `append` <!-- @_lifetime(self: copy self) mutating func append<T>(_ value: T) -->
```

is drawn as `<!-- @lifetime(self: copy self) mutating func append<T>( value: T) -->`, the middle slanted.

MEASURED: 5 of 12515 documents (the pages of `CompatibilitySpan` in the Swift standard library). Before the marks of a comment were kept, the same lines
lost their `<` instead.

Severity: low. A comment is not meant to be read, and the option leaves it out.

## Wanted

The inside of a comment is drawn as it is written: CommonMark reads it as raw HTML (section 6.6), in which no emphasis stands.

## Acceptance

A test with the line above: the drawn words are the written ones. The same in a table cell and a heading. With the option on, nothing is drawn.

## Done

The reader takes a comment, a tag and the other raw HTML of a line whole (ExtendedMarkdown). Held there by `RawHTMLTests` and here, on the page, by
`CommentInALineTests`. In 12515 documents ten got underlines, backticks or a backslash back, the five pages of `CompatibilitySpan` among them, and none lost a
letter.
