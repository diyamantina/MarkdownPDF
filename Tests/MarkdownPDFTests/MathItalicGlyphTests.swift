import Foundation
@testable import MarkdownPDF
import MathTypeset
import Testing

/// A variable of a formula is drawn with its math italic glyph, which lives beyond the first 65,536 characters of Unicode, and the text read back
/// from the PDF is still the letter that was typed.
@Suite("Math: italic variables")
struct MathItalicGlyphTests {
    @Test("the bundled math face is found to cover every math italic letter, Latin and Greek")
    func covered() throws {
        let catalog = try PDFEmbeddedFontCatalog(fonts: .init(math: BundledFonts.latinModernMath))
        let latin = (UInt32(0x1D44E) ... 0x1D467).filter { $0 != 0x1D455 } + (UInt32(0x1D434) ... 0x1D44D)
        let greek = Array(UInt32(0x1D6FC) ... 0x1D71B)
        let missing = (latin + greek + [0x210E, 0x2212]).filter { value in
            !catalog.covers(String(Character(Unicode.Scalar(value) ?? " ")), font: .math)
        }
        #expect(missing.isEmpty, Comment(rawValue: missing.map { String($0, radix: 16) }.joined(separator: " ")))
    }

    @Test("a formula of plain letters is drawn with the math face too, and a page without a formula is not", arguments: [
        ("Take $a - h$ here.", true), ("$$\na - h\n$$", true), ("Take a - h here.", false),
    ])
    func plainLetters(markdown: String, usesMathFace: Bool) throws {
        var options = MarkdownPDF.Render.Options()
        options.mathTypesetting = .enabled
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
        #expect(String(decoding: data, as: UTF8.self).contains("+latinmodern-math") == usesMathFace)
    }

    @Test("inline Greek reads back as the Greek letter")
    func greekReadBack() throws {
        let data = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(mathTypesetting: .enabled)).render(markdown: "Take $\\alpha x$ here.")
        let text = try MarkdownPDF.Inspect.Reader(data: data).pages.flatMap(\.words).map(\.text).joined(separator: " ")
        #expect(text.contains("\u{3B1}") && text.contains("x"), Comment(rawValue: text))
    }

    @Test("inline and display formulas read back as the typed letters", arguments: [
        "Take $a - h$ here.", "$$\na - h\n$$",
    ])
    func readBack(markdown: String) throws {
        var options = MarkdownPDF.Render.Options()
        options.mathTypesetting = .enabled
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
        let text = try MarkdownPDF.Inspect.Reader(data: data).pages.flatMap(\.words).map(\.text).joined(separator: " ")
        #expect(!text.unicodeScalars.contains { (0x1D400 ... 0x1D7FF).contains($0.value) || $0.value == 0x210E }, Comment(rawValue: text))
        // Only the formula puts a lone `a` and a lone `h` on the page.
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        #expect(
            words.contains("a") && words.contains { $0.hasPrefix("h") && $0.count == 1 },
            Comment(rawValue: text.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: " ")),
        )
    }
}
