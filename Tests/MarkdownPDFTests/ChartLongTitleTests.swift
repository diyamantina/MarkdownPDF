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
        let data = try MarkdownPDFRenderer().render(markdown: Self.charts[index])
        let text = PDFInspector(data).text

        #expect(!text.contains("Unsupported"))
        for word in Self.words {
            #expect(text.contains(word), "\(word)")
        }
        // Wrapped: the first and the last word are not shown by one operation.
        #expect(!text.contains(Self.words.joined(separator: " ")))
        try PDFValidation.requireSoundStructure(data, name: "chart-long-title-\(index)")
    }
}
