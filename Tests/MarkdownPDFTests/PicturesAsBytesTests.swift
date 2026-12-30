import Foundation
import MarkdownPDF
import Testing

/// Pictures given in memory are drawn as those of a folder are.
@Suite("A picture can be given as bytes")
struct PicturesAsBytesTests {
    private func picture(width: Int = 96) throws -> (folder: URL, bytes: Data) {
        let folder = try TestImageAssets.directoryWithChartPNG(named: "a.png", width: width)
        return try (folder, Data(contentsOf: folder.appendingPathComponent("a.png")))
    }

    private func render(_ sources: MarkdownPDF.Input.Source...) throws -> MarkdownPDF.Render.Output {
        try MarkdownPDF.Render.Engine().renderWithReport(sources: sources)
    }

    @Test("the PDF is the same, byte for byte, as with the file in a folder")
    func sameAsFile() throws {
        let (folder, bytes) = try picture()
        defer { try? FileManager.default.removeItem(at: folder) }
        let text = "Before.\n\n![gull](a.png)\n\n[![linked](a.png)](https://example.com)"
        let fromFile = try render(.init(markdown: text, assetsBaseURL: folder)), given = try render(.init(markdown: text, images: ["a.png": bytes]))
        #expect(fromFile.data == given.data)
        #expect(given.report.isEmpty)
        // without the picture the page is another one
        #expect(try render(.init(markdown: text)).data != given.data)
    }

    @Test("two sources can give different pictures under one address")
    func sameAddress() throws {
        let (one, narrow) = try picture(width: 48), (two, wide) = try picture(width: 144)
        defer { [one, two].forEach { try? FileManager.default.removeItem(at: $0) } }
        let text = "![gull](a.png)"
        let given = try render(.init(markdown: text, images: ["a.png": narrow]), .init(markdown: text, images: ["a.png": wide]))
        let files = try render(.init(markdown: text, assetsBaseURL: one), .init(markdown: text, assetsBaseURL: two))
        #expect(given.data == files.data)
    }

    @Test("bytes come before the folder, the folder serves the rest, and an address on the web can be given")
    func order() throws {
        let (one, narrow) = try picture(width: 48), (two, wide) = try picture(width: 144)
        defer { [one, two].forEach { try? FileManager.default.removeItem(at: $0) } }
        let text = "![gull](a.png)", web = "https://example.com/a.png"
        #expect(try render(.init(markdown: text, assetsBaseURL: two, images: ["a.png": narrow])).data == render(.init(markdown: text, assetsBaseURL: one)).data)
        #expect(try render(.init(markdown: text, assetsBaseURL: two, images: ["b.png": narrow])).data == render(.init(markdown: text, images: ["a.png": wide])).data)
        #expect(try render(.init(markdown: "![gull](\(web))", images: [web: wide])).data == render(.init(markdown: text, images: ["a.png": wide])).data)
    }

    @Test("bytes that are no picture are named in the report", arguments: [Data(), Data("GIF89a".utf8)])
    func damaged(bytes: Data) throws {
        let output = try render(.init(markdown: "![gull](a.png)", images: ["a.png": bytes]))
        #expect(output.report.lostPictures == [.init(reason: .unsupported, words: "gull", address: "a.png", source: 1, position: 1)])
    }
}
