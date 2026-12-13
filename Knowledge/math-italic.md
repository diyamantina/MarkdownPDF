# Italic variables in a typeset formula

- MEASURED (`MathItalicGlyphTests.covered`): the bundled Latin Modern Math covers the math italic letters, which lie above U+FFFF, only through its format 12 character map. The font reader takes the first Unicode map by default, a format 4 one here, so the math face asks for the full map.
- MEASURED (`MathItalicGlyphTests.readBack`, `greekReadBack`): an inline formula is running text, so what a copy gives comes from `/ToUnicode`. The math face maps its italic letters back to the typed ones. A letter typed as a math italic character in prose and drawn by the math face therefore copies as the plain letter.
- DERIVED (`MarkdownPDF.Render.Engine.resolvedOptions`): a formula of plain letters switches the math face on only with the bundled text faces or none; faces chosen by the caller are kept.
- UNVERIFIED: how a viewer's text selection treats the italic glyphs, beyond this library's own reader.
