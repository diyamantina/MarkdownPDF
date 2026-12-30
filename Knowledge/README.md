# Knowledge: what was learned while building MarkdownPDF

Every claim carries one of three marks: MEASURED (read in a run, with the test or the command that holds it), DOCUMENTED (a document says it, named) and UNVERIFIED (not run). Markdown only.

## Index

- [layout-stack-depth.md](layout-stack-depth.md): why a deeply nested list or quote ended the process, the stack measurement that separates the unfixed layout from the guard, the guard of 16 levels.
- [corpus-method.md](corpus-method.md): the byte baseline of 210 PDFs, how it is made, and the planted faults that prove it can fail.
- [walking-every-rendered-file.md](walking-every-rendered-file.md): how every file the tests render is kept and checked.
- [extended-markdown-move.md](extended-markdown-move.md): the Markdown reader moved to the package ExtendedMarkdown: what moved and what could not, the corpus and test-identifier oracle, and the rule for later commits of the other package.
- [chart-parser-move.md](chart-parser-move.md): the chart parser moved to ExtendedMarkdown, the 210-file corpus identical before and after (baseline digest), and the stale-dependency fault met a third time.
- [formula-structure-plan.md](formula-structure-plan.md): how an inline formula reaches the structure tree today (a formula drawn as text has no element; the box element owns no content), what the free sources say about formulas in tagged PDF, the oracle, the red tests and the plan for issue 90 part 2.
- [pre-push-hook.md](pre-push-hook.md): why a push from a cold worktree failed with "unable to read tree", and the line that cures it.
- [math-spacing-baseline.md](math-spacing-baseline.md): what the TeX spacing between math atoms (from MathTypeset) changed in the 210-PDF corpus: 5 PDFs, positions only, and the one formula the first version lost.
- [wasm32-build.md](wasm32-build.md): `Int` is 32 bits on wasm32 (the progress tile's largest total), the compiler crash on a dependency's docc manifest when the engine is the root package, and the consumer-package build that proves wasm32 compiles, the 64 KiB default wasm stack that nested lists and quotes overflow (linker flag, measured sizes), and the ancestor folder wasmkit needs preopened.
- [linux-cross-build.md](linux-cross-build.md): what could and could not be built for Linux from the Mac.
- [measured/README.md](measured/README.md): the raw numbers behind the notes.
- `bold-in-base-fonts.md`: why bold can look letter-spaced with the unembedded base fonts.
- [math-italic.md](math-italic.md): italic variables: the character map the math face needs, what a copy of a formula gives, which formulas switch the face on.
- [metal-and-data-parallel-work.md](metal-and-data-parallel-work.md): why the performance work here needs no Metal path unless a profile names data-parallel work.
- [skipped-tests.md](skipped-tests.md): why a test must be skipped with a reason and never return early, and how the system fonts are named in one place.
- [public-names.md](public-names.md): how the public types are named, where the root namespace lives, and how to list them.
- [mathtypeset-dependency.md](mathtypeset-dependency.md): a fresh clone takes the newest MathTypeset, and how the renders of two revisions are compared and a difference traced to its commit.
- [chart-answer-key.md](chart-answer-key.md): check a chart against its own axis as a reader sees it, and how the marks are read back.
- [right-to-left-text.md](right-to-left-text.md): the order Arabic and Hebrew are stored in, and what the reader gives back.
- [public-documentation.md](public-documentation.md): the gate that keeps every public symbol documented, and what the DocC build warns about.
- [reader-hostile-files.md](reader-hostile-files.md): what a damaged or hostile file can cost the reader, the bounds, and a test that proved nothing until its control passed.
- [cff-subset.md](cff-subset.md): how a font with named glyphs becomes a small program without touching the page content, what is refused, and why the work needs a limit of its own.
- [truetype-subset.md](truetype-subset.md): the nine tables of a TrueType program in a PDF, what the others weighed, and a test that found its text in a font.
- [numbers-in-page-content.md](numbers-in-page-content.md): a page keeps three decimals of a number, so scale points before writing them; where invisible text under a shape must stand.
- [words-in-a-language.md](words-in-a-language.md): the words the library adds, how a language chooses them, and the test that finds one left out.
- [which-pictures-are-drawn.md](which-pictures-are-drawn.md): where a picture is drawn, where its words are printed, and how a picture given as bytes is told from a file.
- [stopping-a-render.md](stopping-a-render.md): where a render asks whether it was cancelled, and how soon it ends.
- [text-under-a-drawing.md](text-under-a-drawing.md): how a sign that is drawn as a shape stays text for every reader, and why a replacement text alone is not enough.
- [what-code-by-indent-changes.md](what-code-by-indent-changes.md): what the reading of code marked by its indent did to 12515 documents.
- [addresses-in-angle-brackets.md](addresses-in-angle-brackets.md): why `<std::vector>` is no link here, although the specification says so.
- [source-code-in-colour.md](source-code-in-colour.md): the rules of the lexer, what it does not know, and why a low line alone breaks a copied line.
- [space-after-a-box.md](space-after-a-box.md): why a fixed number of points after a table or a rule puts large letters over it, and the rule that holds at every size.
