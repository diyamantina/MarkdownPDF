import Foundation
@testable import MarkdownPDF
import Testing

/// Lines with Hebrew or Arabic in them, read from the written page: what stands where, whatever styles the line holds.
///
/// Every Hebrew letter is drawn by itself, so the pieces of a line from left to right spell what is on the page. A bracket is read as the character
/// of the source, its glyph is the mirrored one.
@Suite("Lines of two directions on the page")
struct BidiLineTests {
    private static let margin = MarkdownPDF.Render.Options().margins.left
    private static let pageWidth = MarkdownPDF.Render.Options.PageSize.a4.width

    private func read(_ markdown: String, tagged: Bool = false) throws -> MarkdownPDF.Inspect.Reader {
        let options = MarkdownPDF.Render.Options(embeddedFonts: .dejaVu, mathTypesetting: .enabled, taggedPDF: tagged ? .enabled : .disabled)
        return try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
    }

    private func lines(_ reader: MarkdownPDF.Inspect.Reader) throws -> [[MarkdownPDF.Inspect.Reader.TextRun]] {
        let runs = try #require(reader.pages.first).runs.filter { !$0.text.isEmpty }
        return Dictionary(grouping: runs) { Int($0.y.rounded()) }.sorted { $0.key > $1.key }.map { $0.value.sorted { $0.x < $1.x } }
    }

    private func drawn(_ markdown: String) throws -> [String] {
        try lines(read(markdown)).map { $0.map(\.text).joined().trimmingCharacters(in: .whitespaces) }
    }

    @Test("a second style changes nothing in the order", arguments: [
        ("\u{5D0}\u{5D1} **\u{5D2}\u{5D3}** \u{5D4}", "\u{5D4} \u{5D3}\u{5D2} \u{5D1}\u{5D0}"),
        ("\u{5D0}\u{5D1} **hello world** \u{5D2}", "\u{5D2} hello world \u{5D1}\u{5D0}"),
        ("\u{5D0}\u{5D1} [hello *world*](https://a.b) \u{5D2}", "\u{5D2} hello world \u{5D1}\u{5D0}"),
        ("see \u{5D0} **\u{5D1}** now", "see \u{5D1} \u{5D0} now"), ("\u{5D0} `b c` \u{5D1}", "\u{5D1} b c \u{5D0}"),
        ("\u{5D0} **1,234** \u{5D1}", "\u{5D1} 1,234 \u{5D0}"), ("\u{5D0} ~~\u{5D1}~~ *\u{5D2}*", "\u{5D2} \u{5D1} \u{5D0}"),
    ])
    func styles(_ markdown: String, _ expected: String) throws {
        #expect(try drawn(markdown) == [expected])
    }

    @Test("a bracket of any kind is drawn turned round and read as it was written", arguments: ["()", "[]", "{}", "<>", "\u{AB}\u{BB}", "\u{2039}\u{203A}", "\u{27E8}\u{27E9}"])
    func brackets(_ pair: String) throws {
        let (open, close) = (String(pair.prefix(1)), String(pair.suffix(1)))
        #expect(try drawn("\u{5D0} \(open)\u{5D1}\(close)") == ["\(close)\u{5D1}\(open) \u{5D0}"])
    }

    @Test("a bracket in shaped text is a piece of its own", arguments: ["\u{628} (\u{628}\u{628})", "\u{5D0} (\u{5D1}\u{5B8}\u{5D2})"])
    func shapedBrackets(_ text: String) throws {
        let line = try #require(lines(read(text)).first)
        let open = try #require(line.first { $0.text.contains("(") })
        let close = try #require(line.first { $0.text.contains(")") })
        #expect(close.x < open.x)
        #expect(open.text == "(")
        #expect(close.text == ")")
    }

    @Test("every line of a paragraph has the direction of the paragraph")
    func paragraph() throws {
        let hebrew = String(repeating: "\u{5D0}\u{5D1} ", count: 40)
        let english = String(repeating: "word ", count: 40)
        let right = try lines(read(hebrew + english + hebrew))
        #expect(right.count > 3)
        for line in right {
            let last = try #require(line.last { !$0.text.allSatisfy { $0 == " " } })
            let end = last.x + last.width
            #expect(end > Self.pageWidth - Self.margin - 5 && end < Self.pageWidth - Self.margin + 5, "\(last)")
        }
        let left = try lines(read(english + hebrew + english))
        for line in left {
            #expect(abs(line[0].x - Self.margin) < 0.01)
        }
    }

    @Test("a line of code begins at the left, and a comment in it can be read")
    func code() throws {
        #expect(try drawn("```swift\nlet a = \"\u{5D0}\u{5D1} \u{5D2}\" + b\nf() // \u{5D3}\u{5D4} c\n\u{5D0} = 1\n```")
            == ["let a = \"\u{5D2} \u{5D1}\u{5D0}\" + b", "f() // \u{5D4}\u{5D3} c", "1 = \u{5D0}"])
    }

    @Test("a formula stands as it is, between its neighbours")
    func formula() throws {
        let line = try #require(lines(read("\u{5D0} $x+1$ \u{5D1} $\\frac{a}{b}$ \u{5D2}")).first { $0.contains { $0.text.contains("\u{5D0}") } })
        func place(_ text: String) throws -> Double {
            try #require(line.first { $0.text.contains(text) }, "\(text) in \(line.map(\.text))").x
        }
        #expect(try place("\u{5D2}") < place("\u{5D1}"))
        #expect(try place("\u{5D1}") < place("\u{5D0}"))
        let one = try place("1")
        #expect(try place("\u{5D1}") < one && one < place("\u{5D0}"))
    }

    @Test("a link in such a line can be pressed, is one element, and goes on in the next line")
    func links() throws {
        let words = String(repeating: "\u{5D0}\u{5D1} word ", count: 25)
        let reader = try read("\u{5D0} [\(words)](https://a.b/c) \u{5D1}", tagged: true)
        let elements = reader.structure.flatMap(\.flattened).filter { $0.type == "Link" }
        #expect(elements.count == 1)
        #expect(reader.links.count == 1)
        #expect(reader.links.first?.target == .uri("https://a.b/c"))
        #expect((reader.links.first?.quadPoints.count ?? 0) >= 16)
    }

    @Test("a control is not drawn and stops nothing", arguments: ["a\u{200E}b", "\u{5D0}\u{200F}!", "**a**\u{200E} b", "\u{202B}a", "`a\u{200E}`"])
    func controls(_ markdown: String) throws {
        let drawn = try drawn(markdown).joined()
        #expect(!drawn.contains("?"))
        #expect(drawn.unicodeScalars.allSatisfy { !(0x200E ... 0x200F).contains($0.value) && !(0x202A ... 0x202E).contains($0.value) })
    }
}
