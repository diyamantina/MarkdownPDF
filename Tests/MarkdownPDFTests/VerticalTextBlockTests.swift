import Foundation
@testable import MarkdownPDF
import Testing

/// A fenced `vertical` block sets its text top to bottom (tategaki): glyphs stack down a
/// line, lines advance right to left, a source line break starts a new column, and the run
/// stays recoverable in reading order (through `/ToUnicode`) with a reading-order extractor.
/// The glyph ids and advances were matched to CoreText in the shaper's own tests; these
/// tests cover the block layout and its PDF output.
@Suite("Vertical text block")
struct VerticalTextBlockTests {
    private static func hiragino() throws -> MarkdownPDF.Render.Options.EmbeddedFonts {
        let data = try SystemFont.hiragino.data()
        return .allRoles(MarkdownPDF.Render.Options.EmbeddedFontSource(data: data, baseName: "HiraginoSansGB", faceIndex: 0))
    }

    /// The x positions of the drawn glyphs, in draw order, read back with
    /// `MarkdownPDF.Inspect.Reader`: each glyph of a vertical line is shown by its own text
    /// operator, so each is one run. Distinct x values are the columns.
    private func characterColumns(_ pdf: Data) throws -> [Double] {
        try MarkdownPDF.Inspect.Reader(data: pdf).pages.flatMap(\.runs).map(\.x)
    }

    @Test("Extracts in reading order across multiple columns", SystemFont.hiragino.installed)
    func extractsInReadingOrder() throws {
        let fonts = try Self.hiragino()
        // Long enough to fill more than one column, so a geometry-only extractor would
        // scramble it; a reading-order extractor must recover the source exactly.
        let text = String(repeating: "\u{3042}\u{3044}\u{3046}\u{3048}\u{304A}\u{3002}", count: 30)
        let pdf = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(embeddedFonts: fonts))
            .render(markdown: "```vertical\n\(text)\n```")
        PDFValidation.expectSoundStructure(pdf, name: "vertical-reading-order")
        // The reader gives the text in the order of the content stream, which is the reading order.
        let extracted = try PDFValidation.text(pdf)
        let extractedScalars = extracted.unicodeScalars.filter { !$0.properties.isWhitespace }
        #expect(Array(extractedScalars) == Array(text.unicodeScalars))
        // It genuinely used more than one column (right-to-left, so x decreases).
        let columns = try Array(Set(characterColumns(pdf).map { ($0 / 5).rounded() * 5 })).sorted(by: >)
        #expect(columns.count >= 2, "expected multiple columns, got \(columns)")
    }

    @Test("A source line break starts a new column to the left", SystemFont.hiragino.installed)
    func newlineStartsColumn() throws {
        let fonts = try Self.hiragino()
        let options = MarkdownPDF.Render.Options(embeddedFonts: fonts)
        // One line, two glyphs: one column.
        let oneLine = try MarkdownPDF.Render.Engine(options: options).render(markdown: "```vertical\n\u{4E00}\u{4E8C}\n```")
        let oneLineColumns = try Set(characterColumns(oneLine).map { ($0 / 5).rounded() })
        #expect(oneLineColumns.count == 1, "one line should be one column, got \(oneLineColumns)")
        // Two lines: two columns, the second to the left of the first.
        let twoLines = try MarkdownPDF.Render.Engine(options: options)
            .render(markdown: "```vertical\n\u{4E00}\u{4E8C}\n\u{4E09}\u{56DB}\n```")
        let twoLineXs = try characterColumns(twoLines)
        let distinct = Array(Set(twoLineXs.map { ($0 / 5).rounded() * 5 }))
        #expect(distinct.count == 2, "two lines should be two columns, got \(distinct)")
        // The first-drawn glyph's column is to the right of the last-drawn glyph's column.
        // Unwrap before comparing: on Swift 6.1 the right operand of a binary
        // #expect is a non-throwing autoclosure, so a nested #require does not compile.
        let firstX = try #require(twoLineXs.first)
        let lastX = try #require(twoLineXs.last)
        #expect(firstX > lastX)
    }

    private func taggedVerticalConformancePDF(fonts: MarkdownPDF.Render.Options.EmbeddedFonts) throws -> Data {
        let options = MarkdownPDF.Render.Options(
            embeddedFonts: fonts,
            title: "Vertical Conformance",
            taggedPDF: .enabled,
            conformance: .pdfUA1AndPDFA2A,
        )
        return try MarkdownPDF.Render.Engine(options: options)
            .render(markdown: "```vertical\n\u{7E26}\u{66F8}\u{304D}\u{3002}\u{300C}\u{5F15}\u{7528}\u{300D}\n```")
    }

    @Test("A tagged vertical block keeps what PDF/UA-1 and PDF/A-2a require of the file", SystemFont.hiragino.installed)
    func keepsConformancePrerequisites() throws {
        let fonts = try Self.hiragino()
        let pdf = try taggedVerticalConformancePDF(fonts: fonts)
        PDFValidation.expectSoundStructure(pdf, name: "vertical-conformance")
        try PDFValidation.expectConformancePrerequisites(pdf, profiles: [.pdfUA1, .pdfA2A])
    }

    @Test(
        "A tagged vertical block is PDF/UA-1 and PDF/A-2a conformant",
        .disabled("not verified: needs a PDF/A and PDF/UA validator inside MarkdownPDF, see Docs/NOT-VERIFIED.md"),
    )
    func conforms() throws {
        _ = try taggedVerticalConformancePDF(fonts: Self.hiragino())
        PDFValidation.notVerified("a full PDF/UA-1 and PDF/A-2a conformance run")
    }

    @Test("Without vertical metrics the block falls back and keeps its text", SystemFont.arial.installed)
    func fallsBackAndKeepsText() throws {
        // An embedded Latin font has no vertical metrics; the block must fall back to a code
        // block that still shows the text rather than rendering tofu.
        let arial = try SystemFont.arial.data()
        let options = MarkdownPDF.Render.Options(embeddedFonts: .allRoles(MarkdownPDF.Render.Options.EmbeddedFontSource(data: arial, baseName: "Arial")))
        let pdf = try MarkdownPDF.Render.Engine(options: options).render(markdown: "```vertical\nHello World\n```")
        let text = try PDFValidation.text(pdf)
        #expect(text.contains("Hello World"))
    }
}
