import Foundation
@testable import MarkdownPDF
import Testing

/// Oracle: the rule of ``CodeBlockSpacingTests``. The distance from a table's bottom border to the top of the next block's first
/// line is the distance from the line before the table to its top border: the paragraph's trailing spacing plus its line height,
/// less the descender. Measured in the content stream.
@Suite("Table spacing")
struct TableSpacingTests {
    private static let tolerance = 0.002
    private static let table = "| Name | Value |\n| --- | --- |\n| one | 1 |\n| two | 2 |\n"

    private static func standardGap(_ size: Double) -> Double {
        size * 6 / 11 + size * 1.24 - size * 0.25
    }

    private func page(_ markdown: String, size: Double) throws -> ContentStreamGeometry.Page {
        let options = MarkdownPDF.Render.Options(baseFontSize: size)
        let geometry = try ContentStreamGeometry(pdf: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
        return try #require(geometry.pages.first)
    }

    /// The table's borders stand between the lowest row and the first: cells are the outlines that hold its words.
    private func edges(_ page: ContentStreamGeometry.Page) throws -> (top: Double, bottom: Double) {
        func cell(_ word: String) throws -> ContentStreamGeometry.Rect {
            let text = try #require(page.texts.first { $0.string.hasPrefix(word) })
            return try #require(page.outlines.first { $0.bottom < text.y && text.y < $0.top })
        }
        return try (cell("Name").top, cell("two").bottom)
    }

    @Test("the gap after a table equals the gap before it, at every text size", arguments: [8.0, 11, 20, 32])
    func paragraphAfterTable(size: Double) throws {
        let page = try page("Intro.\n\n\(Self.table)\nNext.\n", size: size)
        let table = try edges(page)
        let intro = try #require(page.texts.first { $0.string.hasPrefix("Intro") })
        let next = try #require(page.texts.first { $0.string.hasPrefix("Next") })

        let before = intro.bottom - table.top
        let after = table.bottom - next.top
        #expect(abs(before - Self.standardGap(size)) < Self.tolerance, "the gap above was \(before)")
        #expect(abs(after - before) < Self.tolerance, "the gap below \(after) differs from the one above \(before)")
    }

    @Test(
        "what follows a table stays clear of it",
        arguments: [
            "Next.\n", "- item\n", "1. item\n", "- [x] done\n", "# Title\n", "### Title\n", "```\ncode\n```\n", "> quoted\n",
            "$$x + 1$$\n", "<div>html</div>\n", "Words\n\n| a |\n| --- |\n| b |\n",
        ],
        [11.0, 20],
    )
    func nextBlockClearsTheTable(following: String, size: Double) throws {
        let page = try page("\(Self.table)\n\(following)", size: size)
        let bottom = try edges(page).bottom

        let boxes = (page.rects + page.outlines).filter { $0.top < bottom + 0.001 }
        let top = try #require((page.texts.filter { $0.y < bottom }.map(\.top) + boxes.map(\.top)).max())
        #expect(bottom - top >= Self.standardGap(size) - Self.tolerance, "only \(bottom - top) points")
    }

    @Test("a picture after a table stays clear of it", arguments: [11.0, 20])
    func pictureAfterTable(size: Double) throws {
        var encoder = TestPNGEncoder(width: 40, height: 30, colorType: 2, bitDepth: 8, sample: { _, _, _ in 90 })
        encoder.compression = .stored
        let directory = try PDFValidation.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try encoder.encode().write(to: directory.appendingPathComponent("grey.png"))

        let options = MarkdownPDF.Render.Options(baseFontSize: size)
        let pdf = try MarkdownPDF.Render.Engine(options: options).render(markdown: "\(Self.table)\n![grey](grey.png)\n", assetsBaseURL: directory)
        let bottom = try edges(#require(ContentStreamGeometry(pdf: pdf).pages.first)).bottom
        // A picture is drawn into the unit square of its matrix: width 0 0 height x y cm.
        let matrix = try #require(PDFInspector(pdf).streams.compactMap {
            $0.body.firstMatch(of: #/([0-9.]+) 0 0 ([0-9.]+) ([0-9.]+) ([0-9.]+) cm/#)
        }.first)
        let top = try #require(Double(matrix.2)) + #require(Double(matrix.4))
        #expect(bottom - top >= Self.standardGap(size) - Self.tolerance, "only \(bottom - top) points")
    }

    @Test("a table that ends right at the bottom of a page leaves no empty page, and the next text starts at the top of the next")
    func tableAtTheBottomOfThePage() throws {
        let options = MarkdownPDF.Render.Options()
        var seen = 0
        for lines in 30 ... 40 {
            let filler = (1 ... lines).map { "Line \($0)." }.joined(separator: "\n\n")
            func pages(_ markdown: String) throws -> [ContentStreamGeometry.Page] {
                try ContentStreamGeometry(pdf: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)).pages
            }
            let alone = try pages("\(filler)\n\n\(Self.table)")
            let last = try #require(alone.last)
            let room = try edges(last).bottom - options.margins.bottom
            guard alone.count == 1, room < Self.standardGap(11) else {
                continue
            }
            seen += 1
            let followed = try pages("\(filler)\n\n\(Self.table)\nNext.\n")
            #expect(followed.count == 2)
            let next = try #require(followed.last?.texts.first { $0.string.hasPrefix("Next") })
            #expect(next.y > options.pageSize.height - options.margins.top - 20)
        }
        #expect(seen > 0, "no table ended near the bottom")
    }

    @Test("a table that ends the document adds no page")
    func tableAtTheEnd() throws {
        let geometry = try ContentStreamGeometry(pdf: MarkdownPDF.Render.Engine().render(markdown: "Intro.\n\n\(Self.table)"))
        #expect(geometry.pages.count == 1)
    }
}
