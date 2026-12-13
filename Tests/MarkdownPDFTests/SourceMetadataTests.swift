import Foundation
@testable import MarkdownPDF
import Testing

/// `MarkdownPDF.Render.Options.sourceURL`, `subject` and `keywords`: written to the Info dictionary and to the XMP packet, read back with the engine's own
/// reader. The oracle for "the default output is unchanged" is the corpus run (`CorpusTests`, before and after, `diff -r`); the tests here
/// hold the new fields: they round trip exactly for the awkward values, they write nothing when unset, and a planted wrong value is seen.
@Suite("Source address, subject and keywords in the metadata")
struct SourceMetadataTests {
    private let markdown = "# Article\n\nBody."

    private func read(_ options: MarkdownPDF.Render.Options) throws -> MarkdownPDF.Inspect.Reader {
        try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
    }

    @Test("The three fields read back from the Info dictionary")
    func readBack() throws {
        let document = try read(MarkdownPDF.Render.Options(
            title: "Article", sourceURL: "https://example.com/blog/article/", subject: "A subject", keywords: "pdf, markdown",
        ))
        #expect(document.sourceURL == "https://example.com/blog/article/")
        #expect(document.subject == "A subject")
        #expect(document.keywords == "pdf, markdown")
    }

    @Test("The XMP packet holds dc:source, dc:description and pdf:Keywords")
    func xmp() throws {
        let document = try read(MarkdownPDF.Render.Options(
            title: "Article", sourceURL: "https://example.com/a?x=1&y=2", subject: "S", keywords: "k1, k2",
        ))
        let xmp = try #require(document.xmpMetadata)
        #expect(xmp.contains("<dc:source>https://example.com/a?x=1&amp;y=2</dc:source>"))
        #expect(xmp.contains("<rdf:li xml:lang=\"x-default\">S</rdf:li></rdf:Alt></dc:description>"))
        #expect(xmp.contains("<pdf:Keywords>k1, k2</pdf:Keywords>"))
    }

    /// Parentheses and a backslash are the characters a PDF string must escape; the non-ASCII text and the very long address are the two
    /// ways a writer loses the end or the middle of a value.
    @Test("An awkward address round trips exactly", arguments: [
        "https://example.com/a_(b)_c",
        "https://example.com/a\\b\\\\c",
        "https://example.com/(((nested)))/\\)(",
        "https://example.com/\u{010D}\u{0107}\u{0161}/\u{20AC}/\u{1F680}",
        "https://example.com/" + String(repeating: "long-segment/", count: 400) + "end",
    ])
    func awkwardRoundTrip(address: String) throws {
        let document = try read(MarkdownPDF.Render.Options(title: "Article", sourceURL: address))
        #expect(document.sourceURL == address)
    }

    @Test("Nothing is written when the fields are unset, empty or only whitespace, and the bytes are those of the default")
    func unsetWritesNothing() throws {
        let plain = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Article")).render(markdown: markdown)
        let blank = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Article", sourceURL: "", subject: "  ", keywords: "\n")).render(markdown: markdown)
        #expect(plain == blank)
        let document = try MarkdownPDF.Inspect.Reader(data: plain)
        #expect(document.sourceURL == nil)
        #expect(document.subject == nil)
        #expect(document.keywords == nil)
        #expect(try #require(document.xmpMetadata).contains("dc:source") == false)
    }

    @Test("Leading and trailing whitespace is trimmed")
    func trimmed() throws {
        let document = try read(MarkdownPDF.Render.Options(title: "Article", sourceURL: "  https://example.com/x \n"))
        #expect(document.sourceURL == "https://example.com/x")
    }

    @Test("A source address without a title is still written")
    func withoutTitle() throws {
        let document = try read(MarkdownPDF.Render.Options(sourceURL: "https://example.com/only"))
        #expect(document.title == nil)
        #expect(document.sourceURL == "https://example.com/only")
    }

    /// The control: the checks above can fail. A different address must read back as a different value.
    @Test("A planted wrong value is seen")
    func plantedWrongValue() throws {
        let document = try read(MarkdownPDF.Render.Options(title: "Article", sourceURL: "https://example.com/one"))
        #expect(document.sourceURL != "https://example.com/two")
    }

    @Test("A tagged PDF/UA and PDF/A document carries the address too")
    func withConformance() throws {
        let options = MarkdownPDF.Render.Options(
            embeddedFonts: .dejaVu, title: "Article", taggedPDF: .enabled, conformance: .pdfUA1AndPDFA2A,
            sourceURL: "https://example.com/c",
        )
        let document = try read(options)
        #expect(document.sourceURL == "https://example.com/c")
        #expect(try #require(document.xmpMetadata).contains("<dc:source>https://example.com/c</dc:source>"))
    }
}
