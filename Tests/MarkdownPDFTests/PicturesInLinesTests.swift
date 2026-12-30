import Foundation
@testable import MarkdownPDF
import Testing

/// A picture among words is drawn in the line. The answer keys are the matrix each picture is drawn with, the words around it as the reader finds them,
/// and the structure of the tagged document.
@Suite("A picture within a line is drawn in it")
struct PicturesInLinesTests {
    private struct Place {
        var (width, height, x, y): (Double, Double, Double, Double)
    }

    private func bytes(_ width: Int, _ height: Int) throws -> Data {
        let folder = try TestImageAssets.directoryWithChartPNG(named: "a.png", width: width, height: height)
        defer { try? FileManager.default.removeItem(at: folder) }
        return try Data(contentsOf: folder.appendingPathComponent("a.png"))
    }

    private func render(_ markdown: String, _ width: Int = 10, _ height: Int = 8, tagged: Bool = true) throws -> Data {
        let source = try MarkdownPDF.Input.Source(markdown: markdown, images: ["a.png": bytes(width, height)])
        let data = try MarkdownPDF.Render.Engine(options: .init(taggedPDF: tagged ? .enabled : .disabled)).render(sources: [source])
        try PDFValidation.requireSoundStructure(data, name: "picture-in-line")
        #expect(PDFInspector(data).canonicalStructureIssues().isEmpty)
        return data
    }

    private func places(_ data: Data) -> [Place] {
        PDFInspector(data).streams.map(\.body).joined(separator: "\n").matches(of: #/([0-9.]+) 0 0 ([0-9.]+) ([0-9.]+) ([0-9.]+) cm \/Im[0-9]+ Do/#).compactMap {
            guard let width = Double($0.1), let height = Double($0.2), let x = Double($0.3), let y = Double($0.4) else { return nil }
            return Place(width: width, height: height, x: x, y: y)
        }
    }

    private func words(_ data: Data) throws -> [MarkdownPDF.Inspect.Reader.Word] {
        try MarkdownPDF.Inspect.Reader(data: data).pages.flatMap(\.words)
    }

    @Test("between its neighbours, on the line of the letters, as large as it is when it fits", arguments: [false, true])
    func small(tagged: Bool) throws {
        let data = try render("one ![gull](a.png) two", tagged: tagged)
        let place = try #require(places(data).first), read = try words(data)
        #expect(read.map(\.text) == ["one", "two"])
        #expect(place.width == 10 && place.height == 8)
        #expect(place.x >= read[0].x + read[0].width && place.x + place.width <= read[1].x)
        #expect(abs(place.y - read[0].y) < 0.01)
    }

    @Test(
        "a high one is made lower, with its shape kept, and moves no line",
        arguments: ["one PIC two\nthree", "# one PIC two", "| a |\n|---|\n| one PIC two |", "- one PIC two", "Text.[^n]\n\n[^n]: one PIC two"],
    )
    func high(place text: String) throws {
        let with = try render(text.replacing("PIC", with: "![gull](a.png)"), 60, 120), without = try render(text.replacing("PIC", with: "x"), 60, 120)
        let place = try #require(places(with).first), read = try words(with), plain = try words(without).filter { $0.text != "x" }
        #expect(read.map(\.text) == plain.map(\.text) && read.map(\.y) == plain.map(\.y))
        let one = try #require(read.first { $0.text == "one" })
        #expect(abs(place.width * 2 - place.height) < 0.01)
        #expect(abs(place.height - one.fontSize * 1.15) < 0.01 && abs(one.y - place.y - one.fontSize * 0.2) < 0.01)
    }

    @Test("a wide one begins a line and is no wider than it")
    func wide() throws {
        let data = try render("one ![gull](a.png) two", 4000, 60)
        let place = try #require(places(data).first), size = MarkdownPDF.Render.Options().pageSize, margins = MarkdownPDF.Render.Options().margins
        #expect(abs(place.x - margins.left) < 0.01 && place.x + place.width <= size.width - margins.right + 0.01)
        #expect(try words(data).map(\.text) == ["one", "two"])
    }

    @Test("a mark that closes a sentence after a picture does not double it", arguments: ["![gull](a.png)?", "[![gull](a.png)](https://example.com)?"])
    func closingMark(markdown: String) throws {
        #expect(try places(render("x\(markdown)", 4000, 60)).count == 1)
    }

    @Test("it is a figure with its words inside the paragraph, and one without words is named by its file")
    func tags() throws {
        let elements = try MarkdownPDF.Inspect.Reader(data: render("one ![gull](a.png) two ![](a.png) three")).structure.flatMap(\.flattened)
        #expect(elements.map(\.type) == ["Document", "P", "Figure", "Figure"])
        #expect(elements.compactMap(\.alternateText) == ["gull", "a.png"])
    }

    @Test("decoration is drawn and is nothing to hear")
    func decoration() throws {
        let data = try render("one ![](a.png \"decorative\") two")
        #expect(places(data).count == 1)
        #expect(try MarkdownPDF.Inspect.Reader(data: data).structure.flatMap(\.flattened).map(\.type) == ["Document", "P"])
    }

    @Test("in words from right to left it stands between its neighbours too")
    func rightToLeft() throws {
        let markdown = "\u{05D0}\u{05D1} ![gull](a.png) \u{05D2}\u{05D3}"
        let source = try MarkdownPDF.Input.Source(markdown: markdown, images: ["a.png": bytes(10, 8)])
        let data = try MarkdownPDF.Render.Engine().render(sources: [source])
        let place = try #require(places(data).first), read = try words(data).sorted { $0.x < $1.x }
        #expect(read.count == 2 && place.x >= read[0].x + read[0].width - 0.01 && place.x + place.width <= read[1].x + 0.01)
    }

    @Test("a note takes its pictures and its references from its own source")
    func notesOfTwoSources() throws {
        let one = "Text.[^n]\n\n[^n]: ![gull](a.png) and[^m]\n\n[^m]: Deep.", two = "More."
        let sources = try [MarkdownPDF.Input.Source(markdown: one, images: ["a.png": bytes(10, 8)]), .init(markdown: two)]
        let output = try MarkdownPDF.Render.Engine().renderWithReport(sources: sources)
        #expect(output.report.isEmpty && places(output.data).count == 1)
        #expect(try !MarkdownPDF.Inspect.Reader(data: output.data).pages.map(\.text).joined().contains("[^m]"))
    }

    @Test("a picture drawn twice, alone and in a line, is in the file once")
    func once() throws {
        let data = try render("![gull](a.png)\n\none ![gull](a.png) two")
        #expect(places(data).count == 2 && PDFImageObjects(pdf: data).images.count == 1)
    }
}
