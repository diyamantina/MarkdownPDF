import Foundation
@testable import MarkdownPDF
import MathTypeset
import Testing

/// `\widehat` and `\widetilde` are drawn with the forms of the font, and are read back as the ordinary signs are.
@Suite("Math: wide accents")
struct MathWideAccentTests {
    private func render(_ markdown: String) throws -> Data {
        var options = MarkdownPDF.Render.Options()
        options.mathTypesetting = .enabled
        return try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
    }

    private func readBack(_ markdown: String) throws -> String {
        try MarkdownPDF.Inspect.Reader(data: render(markdown)).pages.flatMap(\.words).map(\.text).joined().filter { !$0.isWhitespace }
    }

    @Test("over two letters the sign is a wider one, over one narrow letter the ordinary one", arguments: [("widehat", "hat"), ("widetilde", "tilde")])
    func drawn(wide: String, ordinary: String) throws {
        #expect(try render("$$\n\\\(wide){AB}\n$$") != render("$$\n\\\(ordinary){AB}\n$$"))
        #expect(try render("$$\n\\\(wide){x}\n$$") == render("$$\n\\\(ordinary){x}\n$$"))
    }

    @Test("the text read back is the one of the ordinary sign, displayed and in a line", arguments: [("widehat", "hat"), ("widetilde", "tilde")])
    func spoken(wide: String, ordinary: String) throws {
        #expect(try readBack("$$\n\\\(wide){AB}\n$$") == "\(ordinary)(AB)")
        #expect(try readBack("Take $\\\(wide){AB}$ here.") == "Take\(ordinary)(AB)here.")
    }
}
