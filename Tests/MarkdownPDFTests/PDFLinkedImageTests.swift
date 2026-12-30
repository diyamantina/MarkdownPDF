import Foundation
@testable import MarkdownPDF
import Testing

/// A picture that is all a link holds is drawn as it is without the link, and the link covers it. In a tagged PDF the figure stands inside
/// the link (ISO 32000-1, 14.8.4.4.2). A picture that cannot be drawn leaves its words as the text of the link. The answer key is the same
/// picture without a link, and the library's own reader.
@Suite("Pictures inside links")
struct PDFLinkedImageTests {
    private typealias Element = MarkdownPDF.Inspect.Reader.StructureElement

    private func render(_ markdown: String, tagged: Bool = true) throws -> Data {
        let directory = try TestImageAssets.directoryWithChartPNG()
        defer {
            do {
                try FileManager.default.removeItem(at: directory)
            } catch {
                Issue.record("the fixture could not be removed: \(error)")
            }
        }
        let options = MarkdownPDF.Render.Options(taggedPDF: tagged ? .enabled : .disabled)
        return try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown, assetsBaseURL: directory)
    }

    /// Where each picture is drawn: the numbers of the matrix before its `Do`.
    private func places(_ data: Data) throws -> [[Double]] {
        let content = PDFInspector(data).streams.map(\.body).joined(separator: "\n")
        return content.matches(of: #/([0-9.]+) 0 0 ([0-9.]+) ([0-9.]+) ([0-9.]+) cm \/Im[0-9]+ Do/#).map { match in
            [match.1, match.2, match.3, match.4].compactMap { Double($0) }
        }
    }

    @Test("the picture is drawn where it is drawn without the link, and the link covers it exactly", arguments: [false, true])
    func drawnAndCovered(tagged: Bool) throws {
        let plain = try render("Before.\n\n![A bar chart](local-chart.png)\n\nAfter.", tagged: tagged)
        let linked = try render("Before.\n\n[![A bar chart](local-chart.png)](https://example.com/shop)\n\nAfter.", tagged: tagged)

        let place = try #require(places(linked).first)
        #expect(place.count == 4)
        #expect(try places(linked) == places(plain))
        let pages = try MarkdownPDF.Inspect.Reader(data: linked).pages
        let links = pages.flatMap(\.links)
        #expect(links.map(\.target) == [.uri("https://example.com/shop")])
        let link = try #require(links.first)
        for (found, expected) in zip([link.width, link.height, link.x, link.y], place) {
            #expect(abs(found - expected) < 0.001)
        }
        #expect(try pages.map(\.text) == MarkdownPDF.Inspect.Reader(data: plain).pages.map(\.text))
        try PDFValidation.requireSoundStructure(linked, name: "linked-image-\(tagged)")
        try PDFValidation.writeArtifact(linked, name: "linked-image-\(tagged).pdf")
    }

    @Test("a paragraph holds the link, the link holds the figure and one annotation, and the figure has the words")
    func structure() throws {
        let data = try render("[![A bar chart](local-chart.png)](https://example.com/shop)\n")
        let elements = try MarkdownPDF.Inspect.Reader(data: data).structure.flatMap(\.flattened)
        let paragraph = try #require(elements.first { $0.type == "P" })
        let link = try #require(paragraph.children.first)
        let figure = try #require(link.children.first)

        #expect(elements.map(\.type) == ["Document", "P", "Link", "Figure"])
        #expect(link.annotations.map(\.target) == [.uri("https://example.com/shop")])
        #expect(figure.alternateText == "A bar chart")
        #expect(figure.markedContentCount == 1)
        #expect(PDFInspector(data).canonicalStructureIssues().isEmpty)
    }

    @Test("a linked picture without words is never decoration: it is named by where it leads", arguments: ["", " \"decorative\""])
    func withoutWords(title: String) throws {
        let data = try render("[![](local-chart.png\(title))](https://example.com/shop)\n")
        let figures = try MarkdownPDF.Inspect.Reader(data: data).structure.flatMap(\.flattened).filter { $0.type == "Figure" }

        #expect(figures.map(\.alternateText) == ["https://example.com/shop"])
    }

    @Test("a picture that cannot be drawn leaves its words as the text of the link", arguments: ["https://example.com/button.png", "missing.png"])
    func wordsInstead(source: String) throws {
        let pictured = try render("[![Buy the book ($59)](\(source))](https://example.com/shop)\n")
        let written = try render("[Buy the book ($59)](https://example.com/shop)\n")

        #expect(try MarkdownPDF.Inspect.Reader(data: pictured).pages == MarkdownPDF.Inspect.Reader(data: written).pages)
        #expect(try MarkdownPDF.Inspect.Reader(data: pictured).structure == MarkdownPDF.Inspect.Reader(data: written).structure)
    }

    @Test("a linked picture among words is drawn in the line, and the link covers it")
    func amongWords() throws {
        let data = try render("See [![the chart](local-chart.png)](https://example.com/a) and [![](local-chart.png)](https://example.com/b).\n")
        let pages = try MarkdownPDF.Inspect.Reader(data: data).pages

        #expect(try places(data).count == 2)
        #expect(!pages.map(\.text).joined().contains("chart"))
        for (link, place) in try zip(pages.flatMap(\.links), places(data)) {
            #expect(abs(link.x - place[2]) < 0.001 && abs(link.width - place[0]) < 0.001)
            #expect(link.y <= place[3] + 0.001 && link.y + link.height >= place[3] + place[1] - 0.001)
        }
        #expect(pages.flatMap(\.links).map(\.target) == [.uri("https://example.com/a"), .uri("https://example.com/b")])
    }

    @Test("a link that leads nowhere is no link: the picture is drawn as without it")
    func emptyAddress() throws {
        let data = try render("[![A bar chart](local-chart.png)]()\n")

        #expect(try data == render("![A bar chart](local-chart.png)\n"))
    }

    @Test("the first picture of a list item keeps its marker on its page, with a link as without")
    func listItem() throws {
        // One more paragraph each time, until the picture has met the end of the page.
        var pageCounts: Set<Int> = []
        for count in 20 ..< 40 {
            let filler = String(repeating: "Words.\n\n", count: count)
            let plain = try render(filler + "- ![A bar chart](local-chart.png)\n")
            let linked = try render(filler + "- [![A bar chart](local-chart.png)](https://example.com/shop)\n")

            #expect(try places(linked) == places(plain))
            #expect(try MarkdownPDF.Inspect.Reader(data: linked).pages.map(\.text) == MarkdownPDF.Inspect.Reader(data: plain).pages.map(\.text))
            pageCounts.insert(PDFInspector(linked).pageCount)
        }
        #expect(pageCounts == [1, 2])
    }
}
