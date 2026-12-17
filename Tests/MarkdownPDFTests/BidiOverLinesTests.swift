import Foundation
@testable import MarkdownPDF
import Testing

/// A paragraph of several lines is ordered as one: UAX 9 gives the levels to the paragraph (X1 to I2) and only then makes lines of it (L1, L2).
@Suite("What a paragraph opens goes on in its next line")
struct BidiOverLinesTests {
    private static let width = 120.0

    private func lines(_ markdown: String) throws -> [String] {
        let page = MarkdownPDF.Render.Options.PageSize(width: Self.width + 112, height: 400)
        let margins = MarkdownPDF.Render.Options.Margins(top: 56, right: 56, bottom: 56, left: 56)
        let options = MarkdownPDF.Render.Options(pageSize: page, margins: margins, embeddedFonts: .dejaVu)
        let reader = try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
        let runs = try #require(reader.pages.first).runs.filter { !$0.text.isEmpty }
        return Dictionary(grouping: runs) { Int($0.y.rounded()) }.sorted { $0.key > $1.key }
            .map { $0.value.sorted { $0.x < $1.x }.map(\.text).joined() }
    }

    /// Each line as the algorithm orders it, from the levels of the whole paragraph. `read` are the lines as they are read, with their spaces and controls.
    private func expected(_ read: [String]) -> [String] {
        let levels = MarkdownPDF.Bidi.Levels(Array(read.joined().unicodeScalars)).levelsOfParagraph
        let base = MarkdownPDF.Bidi.Levels(Array(read.joined().unicodeScalars)).base
        var start = 0
        return read.map { line in
            let scalars = Array(line.unicodeScalars)
            let ofLine = MarkdownPDF.Bidi.Levels.ofLine(Array(levels[start ..< start + scalars.count]), scalars: scalars, base: base)
            start += scalars.count
            // An isolate keeps its level and has no glyph; the other controls have none of either.
            var order = scalars.indices.filter { ofLine[$0] != nil && !(0x2066 ... 0x2069).contains(scalars[$0].value) }
            MarkdownPDF.Bidi.Levels.reorder(&order) { ofLine[$0] ?? 0 }
            return String(String.UnicodeScalarView(order.map { scalars[$0] }))
        }
    }

    private func same(_ drawn: [String], _ expected: [String]) {
        #expect(drawn.map { $0.trimmingCharacters(in: .whitespaces) } == expected.map { $0.trimmingCharacters(in: .whitespaces) })
    }

    @Test("an override over three lines turns each of them round, and the text after it is as written")
    func override() throws {
        let read = ["\u{202E}aaaaaaaaaaa bbb ", "ccccccccccc ddd ", "eeee ffff\u{202C} gggg"]
        let drawn = try lines(read.joined())
        same(drawn, ["bbb aaaaaaaaaaa", "ddd ccccccccccc", "ffff eeee gggg"])
        same(drawn, expected(read))
    }

    @Test("an isolate that opens in one line holds its words in the next")
    func isolate() throws {
        // Inside the isolate the Hebrew word stands to the left of the Latin one; the line by itself would put it to the right.
        let read = ["aaaaaaa \u{2067}bbbb 12 ", "cccccccc, 34 \u{5D0}\u{5D1}\u{2069} e"]
        try same(lines(read.joined()), expected(read))
        #expect(expected(read)[1] == "\u{5D1}\u{5D0} cccccccc, 34 e")
        #expect(BidiParagraphOrdering().order(read[1], direction: .leftToRight).visualRuns.map(\.displayText).joined() == "cccccccc, 34 \u{5D1}\u{5D0} e")
    }

    /// X8: what nobody closes ends with the paragraph, not with the line.
    @Test("an isolate that nobody closes holds every line to the end of the paragraph, and the next paragraph is free of it")
    func unclosed() throws {
        let read = ["aaaaaaa \u{2067}bbbb 12 ", "cccccccc, 34 \u{5D0}\u{5D1} e"]
        #expect(expected(read)[1] == "e \u{5D1}\u{5D0} cccccccc, 34")
        let drawn = try lines(read.joined() + "\n\nf \u{5D0} g")
        try #require(drawn.count == 3)
        same(Array(drawn.prefix(2)), expected(read))
        same([drawn[2]], ["f \u{5D0} g"])
    }

    @Test("a line the writer ends goes on as well")
    func forced() throws {
        try same(lines("\u{202E}aaa bbb\\\nccc ddd\u{202C}"), ["bbb aaa", "ddd ccc"])
    }

    @Test("a style in the middle of a line changes nothing")
    func styles() throws {
        let drawn = try lines("\u{202E}aaaaaaaaaaa bbb **ccccccccccc** ddd eeee ffff\u{202C} gggg")
        same(drawn, ["bbb aaaaaaaaaaa", "ddd ccccccccccc", "ffff eeee gggg"])
    }

    @Test("a number at the beginning of a line is that of the paragraph: after an Arabic letter it runs as an Arabic one")
    func numberAfterArabic() {
        // W2: 1+2 after an Arabic letter are Arabic numbers, so the plus between them is no part of a number and the two change places.
        let read = ["\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628}\u{628} ", "1+2 + 3"]
        #expect(expected(read)[1] == "3 + 2+1")
        #expect(BidiParagraphOrdering().order("1+2 + 3", direction: .rightToLeft).visualRuns.map(\.displayText).joined() == "3 + 1+2")
    }

    @Test("a paragraph without such letters has no levels, and one line takes them from itself")
    func nothingToDo() throws {
        #expect(BidiParagraphOrdering().order("a \u{5D0}", direction: .leftToRight, paragraphLevels: [0]) == BidiParagraphOrdering().order("a \u{5D0}", direction: .leftToRight))
        try same(lines("aaaaaaaaaaaaaa bbbb ccccccccccc"), ["aaaaaaaaaaaaaa", "bbbb ccccccccccc"])
    }
}
