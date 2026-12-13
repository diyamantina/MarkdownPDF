import Foundation
@testable import MarkdownPDF
import Testing

@Suite("The words of a text tile are in the structure tree")
struct TileTaggingTests {
    private static let tiles: [(name: String, body: String, list: Bool, link: Bool)] = [
        ("callout", "title: Alphaword\nbody: Betaword with a [gammaword](https://example.com/a).", false, true),
        ("cta", "title: Alphaword\nbody: Betaword.\nprimary: [gammaword](https://example.com/b)", false, true),
        ("hero", "eyebrow: Alphaword\ntitle: Betaword\nprimary: [gammaword](https://example.com/b)", false, true),
        ("cards", "card: Alphaword\nbody: Betaword and [gammaword](https://example.com/c).", true, true),
        ("pill", "label: Alphaword\nstatus: running", false, false),
        ("timeline", "event: Alphaword\ndate: 2026-01-02\nbody: Betaword", true, false),
        ("kpi", "kpi: Alphaword\nvalue: 42\ndelta: +3\nnote: Betaword", true, false),
    ]

    @Test("no figure hides the words: they are paragraphs, links and lists", arguments: tiles.indices)
    func tagged(index: Int) throws {
        let tile = Self.tiles[index]
        let data = try MarkdownPDF.Render.Engine(options: .init(taggedPDF: .enabled))
            .render(markdown: "# Title\n\n```tile \(tile.name)\n\(tile.body)\n```\n")
        let elements = try MarkdownPDF.Inspect.Reader(data: data).structure.flatMap(\.flattened)
        let types = Set(elements.map(\.type))

        #expect(PDFInspector(data).canonicalStructureIssues().isEmpty)
        #expect(!types.contains("Figure"), "\(tile.name): \(types)")
        #expect(types.contains("P"), "\(tile.name): \(types)")
        #expect(types.isSuperset(of: ["L", "LI", "LBody"]) == tile.list, "\(tile.name): \(types)")
        #expect(types.contains("Link") == tile.link, "\(tile.name): \(types)")
        try PDFValidation.requireSoundStructure(data, name: "tile-tagging-\(tile.name)")
    }
}
