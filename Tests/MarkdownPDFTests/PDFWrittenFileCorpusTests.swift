import Foundation
@testable import MarkdownPDF
import Testing

/// Every Markdown document of the fixtures, written four ways, checked from the bytes (issue 69): the reader's structure
/// check and the byte inspector agree that the file is sound, every embedded font is a tagged subset of its own, and
/// every width in `/W` is the width the font program says. The planted faults show each check can fail.
@Suite("Every written file is verified")
struct PDFWrittenFileCorpusTests {
    enum Shape: String, CaseIterable, CustomTestStringConvertible {
        case base, embedded, compressed, conforming

        var testDescription: String {
            rawValue
        }

        var options: MarkdownPDF.Render.Options {
            switch self {
            case .base:
                MarkdownPDF.Render.Options(title: "Corpus")
            case .embedded:
                MarkdownPDF.Render.Options(embeddedFonts: .dejaVu, title: "Corpus")
            case .compressed:
                MarkdownPDF.Render.Options(embeddedFonts: .dejaVu, title: "Corpus", streamCompression: .enabled)
            case .conforming:
                MarkdownPDF.Render.Options(embeddedFonts: .dejaVu, title: "Corpus", conformance: .pdfUA1AndPDFA2A)
            }
        }
    }

    static let documents: [String] = {
        let root = fixtures.path
        let names = FileManager.default.enumerator(atPath: root)?.compactMap { $0 as? String } ?? []
        return names.filter { $0.hasSuffix(".md") }.sorted()
    }()

    private static var fixtures: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures")
    }

    @Test("The corpus is there")
    func corpusIsThere() {
        // An empty list would make the walk below pass by checking nothing.
        #expect(Self.documents.count >= 20, "\(Self.documents)")
    }

    @Test("A written file is sound and its widths are the font's own", arguments: Shape.allCases)
    func writtenFilesAreSound(shape: Shape) throws {
        var refused: [String] = []
        for name in Self.documents {
            let markdown = try String(contentsOf: Self.fixtures.appendingPathComponent(name), encoding: .utf8)
            let data: Data
            do {
                data = try MarkdownPDF.Render.Engine(options: shape.options).render(markdown: markdown)
            } catch TrueTypeGlyphMappingError.missingGlyph {
                refused.append(name)
                continue
            }
            PDFValidation.expectSoundStructure(data, name: "\(name) \(shape)")
            let fonts = try PDFFontWidthCheck.check(data)
            #expect(fonts.issues == [], "\(name) \(shape)")
            #expect(fonts.names.allSatisfy(Self.isSubsetName), "\(name) \(shape): \(fonts.names)")
            #expect(Set(fonts.names.map { $0.prefix(6) }).count == fonts.names.count, "\(name) \(shape): \(fonts.names)")
            #expect((shape == .base) || fonts.compared > 0, "\(name) \(shape): no width was compared")
            let glyphs = try PDFSubsetGlyphCheck.check(data)
            #expect(glyphs.issues == [], "\(name) \(shape)")
            // Only a document with no text at all would show nothing.
            #expect((shape == .base) || glyphs.shown > 0, "\(name) \(shape): no shown code was looked up")
        }
        // A conforming file may not hold a missing glyph, so a document the bundled font cannot show is refused. Those
        // are named here: a new refusal is a finding, not a document quietly left out.
        #expect(refused == (shape == .conforming ? Self.refusedWhenConforming : []), "\(shape)")
    }

    private static let refusedWhenConforming = [
        "cjk-corpus.md", "cjk-diacritics-manuscript.md", "crazy-markdown-torture.md",
    ]

    private static func isSubsetName(_ name: String) -> Bool {
        name.count > 7 && name.prefix(6).allSatisfy { $0.isASCII && $0.isUppercase } && name.dropFirst(6).first == "+"
    }
}

/// The faults planted in a written file, each of which the checks of the corpus walk must report.
@Suite("Planted faults in a written file")
struct PDFWrittenFileFaultTests {
    private typealias Shape = PDFWrittenFileCorpusTests.Shape

    private static func sample() throws -> Data {
        try MarkdownPDF.Render.Engine(options: Shape.embedded.options).render(markdown: "# Title\n\nWide words.")
    }

    /// Replaces the first `needle` with a `replacement` of the same length, so that no offset moves.
    private static func planted(_ data: Data, _ needle: String, _ replacement: String) throws -> Data {
        try #require(needle.utf8.count == replacement.utf8.count)
        let range = try #require(data.range(of: Data(needle.utf8)))
        var copy = data
        copy.replaceSubrange(range, with: Data(replacement.utf8))
        return copy
    }

    @Test("A wrong width is caught")
    func wrongWidthIsCaught() throws {
        let data = try Self.sample()
        let text = String(decoding: data, as: UTF8.self)
        let widths = try #require(text.range(of: "/W ["))
        // The first width of the array, its last digit changed.
        let open = try #require(text.range(of: "[", range: widths.upperBound ..< text.endIndex))
        let close = try #require(text.range(of: "]", range: open.upperBound ..< text.endIndex))
        let width = String(text[open.upperBound ..< close.lowerBound]).trimmingCharacters(in: .whitespaces)
        let wrong = width.dropLast() + (width.hasSuffix("1") ? "2" : "1")
        let head = String(text[widths.lowerBound ..< open.upperBound])
        let spaced = String(text[open.upperBound ..< close.lowerBound])
        let damaged = try Self.planted(data, head + spaced, head + spaced.replacingOccurrences(of: width, with: wrong))

        let issues = try PDFFontWidthCheck.check(damaged).issues
        #expect(issues.count == 1 && issues[0].contains("wide, the font says"), "\(issues)")
        #expect(try PDFFontWidthCheck.check(data).issues == [])
    }

    @Test("A glyph the font holds and no page shows is caught")
    func unshownGlyphIsCaught() throws {
        let data = try Self.sample()
        let text = String(decoding: data, as: UTF8.self)
        // The first word of the heading, "Title": its second letter is written over with its first, so `i` is not shown.
        let shown = try #require(text.firstMatch(of: #/<([0-9A-F]{4})([0-9A-F]{4})([0-9A-F]+)> Tj/#))
        let damaged = try Self.planted(data, String(shown.0), "<\(shown.1)\(shown.1)\(shown.3)> Tj")

        let issues = try PDFSubsetGlyphCheck.check(damaged).issues
        #expect(issues.count == 1 && issues[0].contains("outlines nothing shows"), "\(issues)")
        #expect(try PDFSubsetGlyphCheck.check(data).issues == [])
    }

    /// A CID-keyed CFF face, which goes out as a bare program.
    private static func bareCFFSample() throws -> Data {
        let options = try MarkdownPDF.Render.Options(embeddedFonts: .allRoles(
            MarkdownPDF.Render.Options.EmbeddedFontSource(data: SystemFont.hiragino.data(), baseName: "Hiragino", faceIndex: 0),
        ))
        return try MarkdownPDF.Render.Engine(options: options).render(markdown: "Wide words, \u{6F22}\u{5B57}.")
    }

    @Test("The widths and glyphs of a bare CFF subset are read from its charstrings", SystemFont.hiragino.installed)
    func bareCFFIsCompared() throws {
        let data = try Self.bareCFFSample()
        let widths = try PDFFontWidthCheck.check(data)
        #expect(widths.issues == [] && widths.compared > 8, "\(widths)")
        let glyphs = try PDFSubsetGlyphCheck.check(data)
        #expect(glyphs.issues == [] && glyphs.shown > 8, "\(glyphs)")
    }

    @Test("A wrong width of a bare CFF font is caught", SystemFont.hiragino.installed)
    func wrongCFFWidthIsCaught() throws {
        let data = try Self.bareCFFSample()
        let text = String(decoding: data, as: UTF8.self)
        let widths = try #require(text.firstMatch(of: #//W \[[ ]*[0-9]+ \[[ ]*([0-9]+)/#))
        let width = String(widths.1)
        let wrong = width.dropLast() + (width.hasSuffix("1") ? "2" : "1")
        let damaged = try Self.planted(data, String(widths.0), String(widths.0.dropLast(width.count)) + wrong)

        let issues = try PDFFontWidthCheck.check(damaged).issues
        #expect(issues.count == 1 && issues[0].contains("wide, the font says"), "\(issues)")
    }

    @Test("A reference to no object is caught, and so is the object nothing reaches any more")
    func danglingReferenceIsCaught() throws {
        let data = try Self.sample()
        let text = String(decoding: data, as: UTF8.self)
        let number = try String(#require(text.firstMatch(of: #//FontDescriptor ([0-9]+) 0 R/#)).1)
        // Object 0 is the head of the free list: no file holds it.
        let missing = "0"
        let written = String(repeating: "0", count: number.count)
        let damaged = try Self.planted(data, "/FontDescriptor \(number) 0 R", "/FontDescriptor \(written) 0 R")

        let issues = PDFValidation.structureIssues(damaged)
        #expect(issues.contains { $0.contains("it refers to object \(missing), which the file does not hold") }, "\(issues)")
        #expect(issues.contains("object \(number): nothing reaches it from the trailer"), "\(issues)")
    }
}
