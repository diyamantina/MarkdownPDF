import Foundation
@testable import MarkdownPDF
import Testing

/// A text string of the Info dictionary is PDFDocEncoding or UTF-16BE with a byte order mark (ISO 32000-1, 7.9.2.2). The answer key is
/// Table D.2 (PDFDocEncoding Character Set, Annex D.3): the codes 0x00 to 0x08, 0x0B, 0x0C, 0x0E to 0x17 and 0x7F are undefined, 0x09,
/// 0x0A and 0x0D are defined, and 0x18 to 0x1F are other characters (breve, caron, ...), not controls; in a UTF-16BE string U+001B opens a
/// language escape. So a control character cannot be written as itself: it is left out, as it is from the XMP packet, and the Info string and
/// the packet agree. An ASCII-only text is written as PDFDocEncoding; a text with a character outside ASCII as UTF-16BE, which can carry
/// every control except the ones XML 1.0 forbids (kept out of both for the agreement).
@Suite("The Info text strings follow the PDFDocEncoding table")
struct InfoTextStringTests {
    /// The codes below 0x80 that PDFDocEncoding writes as themselves: tab, line feed, carriage return and 0x20 to 0x7E (Table D.2).
    private static func isWrittenAsItself(_ value: UInt32) -> Bool {
        value == 0x9 || value == 0xA || value == 0xD || (0x20 ... 0x7E).contains(value)
    }

    private func info(_ title: String) throws -> MarkdownPDF.Inspect.Reader {
        try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: title)).render(markdown: "Text"))
    }

    @Test("An ASCII-only title keeps a code PDFDocEncoding defines and loses one it does not", arguments: Array(0 ... 0x7F))
    func asciiOnly(code: Int) throws {
        let scalar = try #require(Unicode.Scalar(UInt32(code)))
        let reader = try info("a\(scalar)b")
        let expected = Self.isWrittenAsItself(UInt32(code)) ? "a\(scalar)b" : "ab"
        #expect(reader.title == expected)
    }

    @Test("A title with a letter outside ASCII keeps every character XML 1.0 allows and loses the others", arguments: [
        0x1, 0x8, 0x9, 0xA, 0xB, 0xD, 0x18, 0x1B, 0x1F, 0x20, 0x7F, 0xFFFE, 0xFFFF,
    ])
    func unicode(code: Int) throws {
        let scalar = try #require(Unicode.Scalar(UInt32(code)))
        let reader = try info("caf\u{E9}\(scalar)x")
        let allowed = [0x9, 0xA, 0xD].contains(code) || (0x20 ... 0xD7FF).contains(code) || (0xE000 ... 0xFFFD).contains(code)
        #expect(reader.title == (allowed ? "caf\u{E9}\(scalar)x" : "caf\u{E9}x"))
    }

    @Test("The same rule holds for the author, the subject, the keywords and the source address")
    func everyField() throws {
        let options = MarkdownPDF.Render.Options(author: "A\u{1}u", sourceURL: "https://example.com/a\u{1B}b", subject: "S\u{2}u", keywords: "k\u{18}w")
        let reader = try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: "Text"))
        #expect(reader.author == "Au")
        #expect(reader.sourceURL == "https://example.com/ab")
        #expect(reader.subject == "Su")
        #expect(reader.keywords == "kw")
    }

    @Test("The Info title and the XMP packet agree: neither holds the character")
    func agreesWithPacket() throws {
        let reader = try info("T\u{1}itle")
        #expect(reader.title == "Title")
        #expect(reader.xmpMetadata?.contains("<rdf:li xml:lang=\"x-default\">Title</rdf:li>") == true)
    }

    /// The control: the answer key can fail. A code the table leaves undefined is not on the list of codes written as themselves.
    @Test("A planted undefined code is seen by the key")
    func plantedFault() {
        #expect(!Self.isWrittenAsItself(0x01))
        #expect(!Self.isWrittenAsItself(0x1B))
        #expect(!Self.isWrittenAsItself(0x7F))
        #expect(Self.isWrittenAsItself(0x41))
    }
}
