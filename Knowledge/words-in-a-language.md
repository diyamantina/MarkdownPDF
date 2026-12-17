# The words the library adds, in a language

- Every word that the writer did not write is a field of `MarkdownPDF.Render.Options.Words`. A new one goes there and into the list of
  `WordsTests`, which compares the count of its list with the type. MEASURED: one word written past the type turns the test red twice, for the
  missing mark and for the word nobody wrote.
- A search for the words in the code found 15 of 29. The others stood in a footer, a tile and the colophon. The test that marks
  each field and then looks for any other word would have found them. MEASURED.
- A sentence is a pattern with named places (`{title}`), so that a language can order the parts. It is read once: a title with braces in it is
  not a place. Held by `WordsTests`.
- A word drawn on the page must have only letters of the base fonts (WinAnsi has š and ž, and not č, ć and đ). A spoken description is
  UTF-16 and may have any. Held by the Croatian page in the base fonts.
- The default title of the contents and of the index is empty and not a word. With a word as the default, nobody can tell a title that was
  chosen from one that was not.
