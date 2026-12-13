import Foundation
@testable import MarkdownPDF
import Testing

@Suite("A chart with a title wider than the page is drawn")
struct ChartLongTitleTests {
    private static let words = (1 ... 30).map { "titleword\($0)" }

    private static let charts = [
        "```chart\ntype: bar\ntitle: \(words.joined(separator: " "))\ncategories: One, Two\nseries: Value = 1, 2\n```\n",
        "```chart\ntype: line\ntitle: \(words.joined(separator: " "))\ncategories: One, Two\nseries: Value = 1, 2\n```\n",
        "```mermaid\npie title \(words.joined(separator: " "))\n\"One\" : 1\n\"Two\" : 2\n```\n",
    ]

    @Test("the title is wrapped, every word is drawn and no source is printed", arguments: charts.indices)
    func wrapped(index: Int) throws {
        let data = try MarkdownPDF.Render.Engine().render(markdown: Self.charts[index])
        let text = PDFInspector(data).text

        #expect(!text.contains("Unsupported"))
        for word in Self.words {
            #expect(text.contains(word), "\(word)")
        }
        // Wrapped: the first and the last word are not shown by one operation.
        #expect(!text.contains(Self.words.joined(separator: " ")))
        try PDFValidation.requireSoundStructure(data, name: "chart-long-title-\(index)")
    }

    @Test("the legend is below the last line of the title", arguments: ["bar", "line"])
    func legendBelowTitle(kind: String) throws {
        let markdown = "```chart\ntype: \(kind)\ntitle: \(Self.words.joined(separator: " "))\ncategories: One, Two\nseries: Legendword = 1, 2\n```\n"
        let words = try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine().render(markdown: markdown)).pages.flatMap(\.words)
        let legend = try #require(words.first { $0.text == "Legendword" })
        let lastOfTitle = try #require(words.first { $0.text == "titleword30" })

        #expect(legend.y < lastOfTitle.y - 8, "legend \(legend.y), title \(lastOfTitle.y)")
    }
}
