import Foundation
@testable import MarkdownPDF
import Testing

/// Oracle: a link is one thing for the reader of the page. Whatever its words are drawn as, all of it can be pressed, and a tagged
/// document holds one `Link` element for it. The boxes are read with the package's own reader.
@Suite("Formulas drawn as boxes inside a link")
struct PDFFormulaInLinkTests {
    private static let address = "https://example.com/a"

    private func read(_ markdown: String, tagged: Bool, width: Double = 595.28) throws -> MarkdownPDF.Inspect.Reader {
        var options = MarkdownPDF.Render.Options(mathTypesetting: .enabled, taggedPDF: tagged ? .enabled : .disabled)
        options.pageSize = MarkdownPDF.Render.Options.PageSize(width: width, height: 841.89)
        return try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
    }

    @Test(
        "every part of the link can be pressed, and it is one element",
        arguments: [
            #"$\frac{a}{b}$"#, #"$\sqrt{x}$"#, #"$\frac{a}{b}$ after"#, #"before $\sqrt{x}$"#, #"the half $\frac{a}{b}$ of it"#,
            #"$x + \frac{a}{b}$"#, #"$\frac{a}{b} + x$"#, #"$\frac{a}{b}$ $\sqrt{x}$"#, #"$\hat{x}$ and **$\frac{1}{2}$**"#,
        ],
        [true, false],
    )
    func wholeLinkIsALink(label: String, tagged: Bool) throws {
        // The same words without the link say how far the link has to reach.
        let plain = try #require(read("\(label) END", tagged: tagged).pages.first)
        let end = try #require(plain.words.last).x
        let reader = try read("[\(label)](\(Self.address)) END", tagged: tagged)
        let links = reader.links

        #expect(!links.isEmpty)
        #expect(links.allSatisfy { $0.target == .uri(Self.address) })
        let left = MarkdownPDF.Render.Options().margins.left
        let covered = links.sorted { $0.x < $1.x }
        #expect(abs((covered.first?.x ?? 0) - left) < 0.01)
        var reach = left
        for link in covered {
            #expect(link.x <= reach + 0.01, "a hole of \(link.x - reach) points")
            reach = max(reach, link.x + link.width)
        }
        // What is left up to the next word is the one space before it.
        #expect(end - reach < 5, "the link ends \(end - reach) points before the next word")

        guard tagged else {
            return
        }
        #expect(links.count == 1)
        let elements = reader.structure.flatMap(\.flattened).filter { $0.type == "Link" }
        #expect(elements.count == 1)
    }

    @Test("the link is as high as the fraction in it", arguments: [true, false])
    func heightOfTheFraction(tagged: Bool) throws {
        let reader = try read("[$\\frac{a}{b}$](\(Self.address)) word", tagged: tagged)
        let link = try #require(reader.links.first)
        let text = try #require(read("[word](\(Self.address))", tagged: tagged).links.first)
        #expect(link.height > text.height * 1.2)
    }

    @Test("a link that wraps before and after a fraction stays one element with one annotation")
    func wrappedLink() throws {
        let words = "one two three four five six"
        let reader = try read("[\(words) $\\frac{a}{b}$ \(words)](\(Self.address))", tagged: true, width: 220)
        #expect(reader.structure.flatMap(\.flattened).filter { $0.type == "Link" }.count == 1)
        #expect(reader.links.count == 1)
    }

    @Test("a fraction beside a link is not part of it")
    func besideALink() throws {
        let reader = try read("[word](\(Self.address)) $\\frac{a}{b}$", tagged: true)
        let alone = try read("[word](\(Self.address))", tagged: true)
        #expect(reader.links.map(\.width) == alone.links.map(\.width))
    }
}
