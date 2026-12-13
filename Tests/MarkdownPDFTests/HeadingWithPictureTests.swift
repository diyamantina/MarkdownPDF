import Foundation
@testable import MarkdownPDF
import Testing

/// A heading and the picture under it are on one page, wherever on the page the heading would fall. The oracle is the
/// pages of the written file: the page that draws the heading is the page that draws the picture.
@Suite("A heading is not left behind by its picture")
struct HeadingWithPictureTests {
    /// Paragraphs above the heading, so that over the cases it falls everywhere on a page.
    private static func filler(_ count: Int) -> String {
        (0 ..< count).map { "Filler paragraph \($0).\n\n" }.joined()
    }

    private static let chain = (1 ..< 30).map { "edge: n\($0) -> n\($0 + 1)" }.joined(separator: "\n")

    private static func flow(_ heading: String, filler count: Int, options: MarkdownPDF.Render.Options = MarkdownPDF.Render.Options()) throws -> MarkdownPDF.Inspect.Reader {
        let markdown = "\(filler(count))\(heading)\n\n```tile flow\ndirection: down\n\(chain)\n```\n"
        return try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
    }

    private static func page(of word: String, in reader: MarkdownPDF.Inspect.Reader) -> Int? {
        reader.pages.firstIndex { $0.words.contains { $0.text == word } }
    }

    @Test("A flow as tall as a page is drawn under its heading", arguments: [0, 1, 8, 20, 30, 36, 40, 44])
    func flowAfterHeading(count: Int) throws {
        for options in [MarkdownPDF.Render.Options(), MarkdownPDF.Render.Options(keepTogether: .sections)] {
            let reader = try Self.flow("## Zebra", filler: count, options: options)
            let heading = try #require(Self.page(of: "Zebra", in: reader))
            #expect(Self.page(of: "n1", in: reader) == heading)
            #expect(Self.page(of: "n30", in: reader) == heading)
            #expect(reader.pages[heading].words.allSatisfy { $0.y >= 54 - 0.01 })
        }
    }

    @Test("Two headings in a row go with the flow", arguments: [0, 36, 44])
    func twoHeadings(count: Int) throws {
        let reader = try Self.flow("## Zebra\n\n### Quagga", filler: count)
        let heading = try #require(Self.page(of: "Zebra", in: reader))
        #expect(Self.page(of: "Quagga", in: reader) == heading)
        #expect(Self.page(of: "n30", in: reader) == heading)
    }

    @Test("A tall Mermaid chart is drawn under its heading", arguments: [0, 8, 30, 40, 44])
    func mermaidAfterHeading(count: Int) throws {
        let steps = (1 ..< 14).map { "  n\($0) --> n\($0 + 1)" }.joined(separator: "\n")
        let markdown = "\(Self.filler(count))## Zebra\n\n```mermaid\nflowchart TD\n\(steps)\n```\n"
        let reader = try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine().render(markdown: markdown))
        let heading = try #require(Self.page(of: "Zebra", in: reader))
        #expect(Self.page(of: "n1", in: reader) == heading, "\(reader.pages.map { $0.words.count })")
    }

    /// The content streams of the file in page order: the file is written uncompressed.
    private static func streams(of data: Data) -> [String] {
        (String(data: data, encoding: .isoLatin1) ?? "")
            .components(separatedBy: "\nendstream")
            .compactMap { $0.components(separatedBy: "stream\n").last }
            .filter { $0.contains("BT") || $0.contains(" Do") }
    }

    @Test("A tall image is drawn under its heading", arguments: [0, 8, 30, 40, 44], [0.5, 1.0])
    func imageAfterHeading(count: Int, fraction: Double) throws {
        let directory = try TestImageAssets.directoryWithChartPNG(width: 200, height: 900)
        defer {
            do {
                try FileManager.default.removeItem(at: directory)
            } catch {
                Issue.record(error)
            }
        }
        var options = MarkdownPDF.Render.Options()
        options.imageMaxHeightFraction = fraction
        let markdown = "\(Self.filler(count))## Zebra\n\n![bars](local-chart.png)\n"
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown, assetsBaseURL: directory)
        let streams = Self.streams(of: data)
        let heading = try #require(streams.firstIndex { $0.contains("Zebra") })
        #expect(streams.firstIndex { $0.contains(" Do") } == heading)
    }

    @Test("A picture that fits under its heading is not moved and not shrunk")
    func shortPictureStays() throws {
        let markdown = "## Zebra\n\n```tile flow\nedge: a -> b\n```\n"
        let reader = try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine().render(markdown: markdown))
        #expect(reader.pages.count == 1)
        let left = try #require(reader.pages[0].words.first { $0.text == "a" })
        let right = try #require(reader.pages[0].words.first { $0.text == "b" })
        // The boxes are 200 units apart and one unit is one point at full size. Each word is centred in its box.
        #expect(abs((right.x + right.width / 2) - (left.x + left.width / 2) - 200) < 0.01)
    }
}
