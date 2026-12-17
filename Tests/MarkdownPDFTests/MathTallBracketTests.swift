import Foundation
@testable import MarkdownPDF
import MathTypeset
import Testing

/// Tall brackets are drawn with the font's own forms, and the text read back from the PDF still has each bracket once.
@Suite("Math: tall brackets")
struct MathTallBracketTests {
    private func glyphs() throws -> MathTypeset.Layout.GlyphSource {
        let catalog = try PDFEmbeddedFontCatalog(fonts: .init(math: BundledFonts.latinModernMath), parseMathTables: true)
        return try #require(catalog.entry(for: .math)?.mathGlyphs?.source)
    }

    /// Read from Latin Modern Math with the outline reader of MathTypeset: the parenthesis reaches from -248 to 748.
    @Test("the bundled face gives its glyphs, their boxes and their tall forms")
    func source() throws {
        let source = try glyphs()
        let glyph = try #require(source.glyphID("("))
        #expect(glyph == 9 && source.advance(glyph) == 389)
        #expect(source.bounds(glyph).map { [$0.minY, $0.maxY] } == [-248, 748])
        #expect(source.variants.verticalConstructions.contains { $0.glyphID == glyph && $0.assembly != nil })
        #expect(source.glyphID("\u{E000}") == nil)
    }

    private func readBack(_ formula: String) throws -> String {
        var options = MarkdownPDF.Render.Options()
        options.mathTypesetting = .enabled
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: formula)
        return try MarkdownPDF.Inspect.Reader(data: data).pages.flatMap(\.words).map(\.text).joined().filter { !$0.isWhitespace }
    }

    @Test("a bracket joined from pieces reads back once", arguments: [
        (#"\left(\frac{1}{2}\right)"#, "(frac(1,2))"),
        (#"\left[\frac{1}{2}\right]"#, "[frac(1,2)]"),
        (#"\left\{\frac{1}{2}\right\}"#, "{frac(1,2)}"),
        (#"\left.\frac{1}{2}\right|"#, "frac(1,2)|"),
        (#"\begin{pmatrix}1\\2\\3\end{pmatrix}"#, "(1;2;3)"),
        (#"\Bigg( 1 \Bigg)"#, "(1)"),
        (#"\left(a\middle|\frac{1}{2}\right)"#, "(a|frac(1,2))"),
        (#"\left\{a\middle|b\middle|\frac{1}{2}\right\}"#, "{a|b|frac(1,2)}"),
    ])
    func once(formula: String, wanted: String) throws {
        #expect(try readBack("$$\n\(formula)\n$$") == wanted)
    }

    /// The font draws the foot of a square bracket and of a floor with one glyph, and a bar with two characters.
    @Test("formulas that share pieces stand in one document")
    func sharedPieces() throws {
        let formulas = [
            #"\left[\frac{1}{2}\right]"#, #"\left|\frac{1}{2}\right|"#, #"\left\langle\frac{1}{2}\right\rangle"#,
            #"\left/\frac{1}{2}\right\backslash"#, #"\begin{vmatrix}1\\2\end{vmatrix}"#, #"a \mid b"#,
        ]
        let text = try readBack(formulas.map { "$$\n\($0)\n$$" }.joined(separator: "\n\n"))
        #expect(text == #"[frac(1,2)]|frac(1,2)|<frac(1,2)>/frac(1,2)\|1;2|a|b"#)
    }

    @Test("a typed angle bracket and the command can stand in one document")
    func angles() throws {
        let text = try readBack("$$\n\\left\\langle x \\right\\rangle\n$$\n\n$$\n\u{27E8} x \u{27E9}\n$$")
        #expect(text.filter { $0 == "x" }.count == 2, Comment(rawValue: text))
    }

    /// Pieces painted one after the other are darker where their soft edges overlap. The parenthesis has three pieces and one
    /// repeated, each one contour.
    @Test("a joined bracket is one filled path, a ready form is text")
    func oneShape() throws {
        let catalog = try PDFEmbeddedFontCatalog(fonts: .init(math: BundledFonts.latinModernMath), parseMathTables: true)
        let entry = try #require(catalog.entry(for: .math))
        let glyphs = try #require(entry.mathGlyphs)
        let source = glyphs.source
        let base = try #require(source.glyphID("("))
        let construction = try #require(source.variants.verticalConstructions.first { $0.glyphID == base })
        let pieces = try #require(construction.assembly).parts.map(\.glyphID)
        let joined = MathTypeset.Layout.Glyph(
            text: "(",
            parts: pieces.enumerated().map { .init(glyphID: $1, x: 0, y: Double($0) * 10) },
            size: 10,
            color: .black,
        )
        #expect(try glyphs.text(of: joined) == nil)
        let segments = glyphs.segments(of: joined)
        #expect(pieces.count == 3 && segments.count {
            if case .move = $0 {
                true
            } else {
                false
            }
        } == 3)

        let page = PDFPageCanvas()
        try page.drawMathGlyph(joined, glyphs: glyphs, fontResource: entry.resource, x: 0, y: 0)
        // The page keeps three decimals of a number: the scale of a font unit would not survive that, points do.
        #expect(page.commands.contains("1 0 0 1 0 0 cm"), Comment(rawValue: page.commands))
        let top = try #require(source.bounds(pieces[2])).maxY
        let highest = segments.flatMap { segment -> [Double] in
            switch segment {
            case let .move(point), let .line(point): [point.y]
            case let .curve(_, _, end): [end.y]
            case .close: []
            }
        }.max()
        #expect(abs((highest ?? 0) - (20 + top * 10 / 1000)) < 1e-9)
        // One fill, and the character once in the mode that paints nothing.
        let words = page.commands.split(whereSeparator: \.isWhitespace)
        #expect(words.count { $0 == "f" } == 1 && words.count { $0 == "Tj" } == 1, Comment(rawValue: page.commands))
        #expect(page.commands.contains("3 Tr"))

        let ready = MathTypeset.Layout.Glyph(text: "(", parts: [.init(glyphID: pieces[0], x: 0, y: 0)], size: 10, color: .black)
        #expect(try glyphs.text(of: ready)?.glyphs.map(\.glyphID) == [pieces[0]])
    }

    /// Made up of the ordinary parenthesis twice, 8 points apart: the middle of both is 4 points above the middle of the lower one, and so is
    /// the line.
    @Test("the character under a joined bracket stands on the line of the formula")
    func line() throws {
        let catalog = try PDFEmbeddedFontCatalog(fonts: .init(math: BundledFonts.latinModernMath), parseMathTables: true)
        let glyphs = try #require(catalog.entry(for: .math)?.mathGlyphs)
        let twice = MathTypeset.Layout.Glyph(text: "(", parts: [.init(glyphID: 9, x: 0, y: 0), .init(glyphID: 9, x: 0, y: 8)], size: 10, color: .black)
        #expect(abs(glyphs.line(of: twice) - 4) < 1e-9, "\(glyphs.line(of: twice))")
    }

    @Test("a pair in a line of text grows too")
    func inline() throws {
        #expect(try readBack(#"Take $\left(\frac{1}{2}\right)$ here."#) == "Take(frac(1,2))here.")
    }
}
