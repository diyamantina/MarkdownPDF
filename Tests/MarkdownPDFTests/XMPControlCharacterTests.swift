import Foundation
@testable import MarkdownPDF
import Testing

/// The XMP packet is XML 1.0 and must be well formed whatever the document's texts hold. XML 1.0 allows only these characters (the `Char`
/// production): U+0009, U+000A, U+000D, U+0020 to U+D7FF, U+E000 to U+FFFD and U+10000 to U+10FFFF. A text that holds any other, a control
/// such as U+0001 or the noncharacter U+FFFE, cannot be written as it is, not even as a character reference (XML 1.0 forbids those too), so
/// it is left out of the packet. The production is the oracle, checked on the packet's text.
@Suite("The XMP packet holds only characters XML 1.0 allows")
struct XMPControlCharacterTests {
    private static func isXMLChar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x9, 0xA, 0xD, 0x20 ... 0xD7FF, 0xE000 ... 0xFFFD, 0x10000 ... 0x10FFFF:
            true
        default:
            false
        }
    }

    private func packet(_ options: MarkdownPDF.Render.Options) throws -> String {
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: "Text")
        return try #require(MarkdownPDF.Inspect.Reader(data: data).xmpMetadata)
    }

    private static let forbidden: [String] = ["\u{1}", "\u{8}", "\u{B}", "\u{C}", "\u{1F}", "\u{FFFE}", "\u{FFFF}"]

    @Test("A forbidden character in any text is left out of the packet", arguments: forbidden)
    func leftOut(character: String) throws {
        let options = MarkdownPDF.Render.Options(
            title: "T\(character)itle",
            author: "A\(character)uthor",
            sourceURL: "https://example.com/a\(character)b",
            subject: "S\(character)ubject",
            keywords: "k\(character)eywords",
        )
        let text = try packet(options)
        #expect(text.unicodeScalars.allSatisfy(Self.isXMLChar))
        #expect(text.contains("Title"))
        #expect(text.contains("Author"))
        #expect(text.contains("example.com/ab"))
        #expect(text.contains("Subject"))
        #expect(text.contains("keywords"))
    }

    @Test("The packet of ordinary texts is unchanged: accents, an emoji, a tab and a line feed stay, markup is escaped")
    func ordinaryTextsStay() throws {
        let options = MarkdownPDF.Render.Options(title: "Caf\u{E9} \u{1F680}\tA & B < C\nD")
        let text = try packet(options)
        #expect(text.unicodeScalars.allSatisfy(Self.isXMLChar))
        #expect(text.contains("Caf\u{E9} \u{1F680}\tA &amp; B &lt; C\nD"))
    }

    /// Measured: the Info dictionary reads back the control character as a question mark (`T?itle`), so the Info entry is altered, not
    /// kept; it is valid and is not part of this fix. Only that the title is still there and the file reads is asserted.
    @Test("The Info dictionary still holds the title around the control character")
    func infoKeepsText() throws {
        let data = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "T\u{1}itle")).render(markdown: "Text")
        let reader = try MarkdownPDF.Inspect.Reader(data: data)
        #expect(reader.title?.hasPrefix("T") == true)
        #expect(reader.title?.hasSuffix("itle") == true)
    }

    /// The control: the oracle can fail. A packet text with a forbidden character is not accepted by it.
    @Test("A planted forbidden character is seen by the check")
    func plantedFault() {
        #expect(!"<x>\u{1}</x>".unicodeScalars.allSatisfy(Self.isXMLChar))
        #expect("<x>\u{9}\u{A}\u{D}</x>".unicodeScalars.allSatisfy(Self.isXMLChar))
    }
}
