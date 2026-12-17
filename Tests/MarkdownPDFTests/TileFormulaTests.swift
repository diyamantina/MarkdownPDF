import Foundation
@testable import MarkdownPDF
import Testing

@Suite("A formula in the text of a boxed tile is typeset")
struct TileFormulaTests {
    private static let fraction = "$\\frac{\\alpha}{2}$"

    private static let tiles: [(name: String, body: String)] = [
        ("callout", "title: T\nbody: Half \(fraction) end."),
        ("cta", "title: T\nbody: Half \(fraction) end."),
        ("hero", "eyebrow: \(fraction)\ntitle: T"),
        ("cards", "card: T\nbadge: \(fraction)\nbody: B."),
    ]

    private func render(_ markdown: String) throws -> Data {
        try MarkdownPDF.Render.Engine(options: .init(mathTypesetting: .enabled, taggedPDF: .enabled)).render(markdown: markdown)
    }

    private func structureTypes(_ data: Data) throws -> Set<String> {
        try Set(MarkdownPDF.Inspect.Reader(data: data).structure.flatMap(\.flattened).map(\.type))
    }

    @Test("a document whose only formula is in a tile has the math face and, as a paragraph would, a Formula", arguments: tiles.indices)
    func typeset(index: Int) throws {
        let tile = Self.tiles[index]
        let data = try render("```tile \(tile.name)\n\(tile.body)\n```\n")
        let paragraph = try render("Half \(Self.fraction) end.\n")

        #expect(PDFInspector(data).text.contains("+latinmodern-math"), "\(tile.name)")
        #expect(try structureTypes(paragraph).contains("Formula"))
        #expect(try structureTypes(data).contains("Formula"), "\(tile.name)")
        #expect(PDFInspector(data).canonicalStructureIssues().isEmpty)
        try PDFValidation.requireSoundStructure(data, name: "tile-formula-\(tile.name)")
    }

    @Test("a formula drawn as text, with no fraction or root, loads the math face too")
    func textFormula() throws {
        let data = try render("```tile callout\ntitle: T\nbody: Sum $\\sum_i x_i \\le \\alpha$ end.\n```\n")

        #expect(PDFInspector(data).text.contains("+latinmodern-math"))
    }

    @Test("a tile without a formula, and a code block that looks like one, load no math face")
    func noFormulaNoFace() throws {
        let data = try render("```tile callout\ntitle: It costs $5 and $10.\n```\n\n```\n$\\alpha$\n```\n")

        #expect(!PDFInspector(data).text.contains("+latinmodern-math"))
    }
}
