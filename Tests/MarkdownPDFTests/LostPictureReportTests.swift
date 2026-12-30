import Foundation
import MarkdownPDF
import Testing

/// A picture that is printed as its words is named in the report of the render.
@Suite("The report names every picture that is not drawn")
struct LostPictureReportTests {
    private typealias LostPicture = MarkdownPDF.Render.Report.LostPicture

    /// A folder with one picture that can be drawn, one that is broken and one of another kind.
    private func folder() throws -> URL {
        let folder = try TestImageAssets.directoryWithChartPNG(named: "good.png")
        try Data(contentsOf: folder.appendingPathComponent("good.png")).prefix(40).write(to: folder.appendingPathComponent("cut.png"))
        try Data("GIF89a".utf8).write(to: folder.appendingPathComponent("old.gif"))
        return folder
    }

    private func render(_ sources: String..., options: MarkdownPDF.Render.Options = .init()) throws -> MarkdownPDF.Render.Output {
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        return try MarkdownPDF.Render.Engine(options: options).renderWithReport(sources: sources.map { MarkdownPDF.Input.Source(markdown: $0, assetsBaseURL: folder) })
    }

    @Test("each with its reason, its words, its address and its place")
    func reasons() throws {
        let output = try render(
            "![fine](good.png)\n\n![cut](cut.png)\n\n![](old.gif)",
            "![gone](none.png)\n\n![far](https://example.com/a.png)\n\nA ![gull](good.png) flies.[^n]\n\n[^n]: > ![tern](good.png)",
        )
        #expect(output.report.lostPictures == [
            LostPicture(reason: .unsupported, words: "cut", address: "cut.png", source: 1, position: 2),
            LostPicture(reason: .unsupported, words: "", address: "old.gif", source: 1, position: 3),
            LostPicture(reason: .unreadable, words: "gone", address: "none.png", source: 2, position: 1),
            LostPicture(reason: .remote, words: "far", address: "https://example.com/a.png", source: 2, position: 2),
            LostPicture(reason: .withinNote, words: "tern", address: "good.png", source: 2, position: 4),
        ])
        #expect(!output.report.isEmpty)
    }

    @Test("a picture that is drawn is not in it, alone or alone in a link, in a quotation and a list")
    func drawn() throws {
        let output = try render("![a](good.png)\n\n[![b](good.png)](https://example.com)\n\n> ![c](good.png)\n\n- ![d](good.png)")
        #expect(output.report.lostPictures.isEmpty && output.report.isEmpty)
    }

    /// The pages are the answer key: what is not drawn has its words on them, and what is drawn is a figure of the tagged PDF.
    @Test("the report and the pages agree for every place and every file", arguments: ["good.png", "cut.png", "old.gif", "none.png", "https://example.com/a.png"])
    func agreesWithThePages(address: String) throws {
        let places = [
            "PIC", "[PIC](https://example.com)", "one PIC two", "[one PIC](https://example.com)", "# PIC", "## Head PIC", "**PIC**", "> PIC", "> one PIC", "- PIC", "- one PIC",
            "1. PIC\n\n   PIC", "| a | b |\n|---|---|\n| PIC | c |", "Text.[^n]\n\n[^n]: PIC", "Text.[^n]\n\n[^n]: > PIC", "Text.[^n]\n\n[^n]: one PIC", "PIC PIC", "~~PIC~~",
        ]
        for place in places {
            var count = 0
            let markdown = place.components(separatedBy: "PIC").reduce(into: "") { text, part in
                if count > 0 {
                    text += "![gull\(count)](\(address))"
                }
                text += part
                count += 1
            }
            let output = try render(markdown, options: .init(taggedPDF: .enabled)), read = try MarkdownPDF.Inspect.Reader(data: output.data)
            let shown = Set(read.structure.flatMap(\.flattened).compactMap(\.alternateText).filter { $0.hasPrefix("gull") })
            let all = Set((1 ..< count).map { "gull\($0)" }), lost = Set(output.report.lostPictures.map(\.words))
            #expect(lost == all.subtracting(shown), "\(place) with \(address): report \(lost), drawn \(shown)")
            for words in lost {
                #expect(read.text.contains(words), "\(place) with \(address): \(read.text)")
            }
        }
    }

    @Test("the pictures of the colophon belong to one more source")
    func colophon() throws {
        let output = try render("Text.", options: .init(colophon: .enabled(markdown: "# End\n\nA ![mark](x.png) here.")))
        #expect(output.report.lostPictures.map(\.source) == [2] && output.report.lostPictures.map(\.words) == ["mark"])
    }

    @Test("a render that must draw every letter does not fail for a picture")
    func policy() throws {
        var strict = MarkdownPDF.Render.Options()
        strict.undrawnCharacters = .fail
        #expect(try render("A ![gull](none.png) flies.", options: strict).report.lostPictures.count == 1)
    }

    @Test("what happened is said in a sentence")
    func sentences() {
        func sentence(_ reason: LostPicture.Reason, _ words: String = "a gull") -> String {
            LostPicture(reason: reason, words: words, address: "in/g.png", source: 2, position: 3).sentence
        }
        #expect(sentence(.withinNote) == "The picture \"a gull\" (in/g.png, picture 3 of source 2) is not drawn: it stands in a quotation, a list or a table of a note.")
        #expect(sentence(.remote, "") == "The picture in/g.png (picture 3 of source 2) is not drawn: it is on the web.")
        #expect(sentence(.unreadable, "") == "The picture in/g.png (picture 3 of source 2) is not drawn: its file cannot be read.")
        #expect(sentence(.unsupported, "") == "The picture in/g.png (picture 3 of source 2) is not drawn: its file is no JPEG or PNG, or it is damaged.")
    }
}
