import Foundation
@testable import MarkdownPDF
import Testing

/// A number in a damaged or hostile file must end in an error that says so, never in a trap that ends the process.
/// The oracle is the contract of ``MarkdownPDF/Inspect/Reader``: it reads a file or throws ``MarkdownPDF/Inspect/Reader/ReadError``.
@Suite("Numbers read from a file that no machine integer holds")
struct PDFReaderHostileNumberTests {
    /// The parts of a one page file, each of which a case replaces with something hostile.
    struct Parts {
        var font = "/FirstChar 65 /Widths [500]"
        var content = "BT /F1 12 Tf 20 250 Td (A) Tj ET"
        var length: String?
        var xrefHeader: String?
        var trailerExtra = ""
        var size: String?
        var start: String?
        var characterMap: String?
        var pageCount = "1"
    }

    private static func file(_ parts: Parts) -> Data {
        var objects = [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count \(parts.pageCount) >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
            "<< /Length \(parts.length ?? String(parts.content.utf8.count)) >>\nstream\n\(parts.content)\nendstream",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica \(parts.font)\(parts.characterMap == nil ? "" : " /ToUnicode 6 0 R") >>",
        ]
        if let map = parts.characterMap {
            objects.append("<< /Length \(map.utf8.count) >>\nstream\n\(map)\nendstream")
        }
        var text = "%PDF-1.4\n"
        var offsets: [Int] = []
        for (index, object) in objects.enumerated() {
            offsets.append(text.utf8.count)
            text += "\(index + 1) 0 obj\n\(object)\nendobj\n"
        }
        let xref = text.utf8.count
        text += "xref\n\(parts.xrefHeader ?? "0 \(offsets.count + 1)")\n0000000000 65535 f \n"
        for offset in offsets {
            text += String(repeating: "0", count: 10 - String(offset).count) + "\(offset) 00000 n \n"
        }
        text += "trailer\n<< /Size \(parts.size ?? String(offsets.count + 1)) /Root 1 0 R \(parts.trailerExtra) >>\n"
        text += "startxref\n\(parts.start ?? String(xref))\n%%EOF\n"
        return Data(text.utf8)
    }

    private static let hostile: [(name: String, parts: Parts)] = [
        ("startxref above Int", Parts(start: "1e30")),
        ("startxref not a number", Parts(start: "nan")),
        ("cross-reference count below zero", Parts(xrefHeader: "0 -1")),
        ("cross-reference count above Int", Parts(xrefHeader: "0 1e30")),
        ("cross-reference first object near Int.max", Parts(xrefHeader: "9223372036854774784 5000")),
        ("trailer /Prev above Int", Parts(trailerExtra: "/Prev 1e30")),
        ("stream length above Int", Parts(length: "1e30")),
        ("stream length near Int.max", Parts(length: "9223372036854774784")),
        ("stream length infinite", Parts(length: "inf")),
        ("first character above Int", Parts(font: "/FirstChar 1e30 /Widths [500]")),
        ("first character below zero", Parts(font: "/FirstChar -5 /Widths [500]")),
        ("character map range of four billion codes", Parts(characterMap: "1 beginbfrange <000000> <FFFFFF> <0041> endbfrange")),
    ]

    @Test("The unchanged file reads")
    func control() throws {
        let document = try MarkdownPDF.Inspect.Reader(data: Self.file(Parts()))
        #expect(document.pages.first?.lines == ["A"])
        #expect(MarkdownPDF.Inspect.Reader.structureIssues(in: Self.file(Parts())).isEmpty)
    }

    @Test("A hostile number is refused as a fault of the file", arguments: 0 ..< 12)
    func refused(index: Int) {
        let (name, parts) = Self.hostile[index]
        let data = Self.file(parts)
        let error = #expect(throws: MarkdownPDF.Inspect.Reader.ReadError.self, "\(name)") {
            _ = try MarkdownPDF.Inspect.Reader(data: data)
        }
        guard case .malformed = error else {
            Issue.record("\(name): \(String(describing: error))")
            return
        }
        #expect(!MarkdownPDF.Inspect.Reader.structureIssues(in: data).isEmpty, "\(name)")
    }

    @Test("Every case is run")
    func everyCase() {
        #expect(Self.hostile.count == 12)
    }

    @Test("A composite font's width table cannot name codes no font has", arguments: ["[1e30 [500]]", "[0 2000000000 500]", "[65535 [500 500]]", "[-1 [500]]"])
    func compositeWidths(table: String) {
        let font = "/Encoding /Identity-H /DescendantFonts [<< /W \(table) >>]"
        let text = String(decoding: Self.file(Parts(font: font)), as: UTF8.self)
        let data = Data(text.replacingOccurrences(of: "/Subtype /Type1 ", with: "/Subtype /Type0 ").utf8)
        let error = #expect(throws: MarkdownPDF.Inspect.Reader.ReadError.self) {
            _ = try MarkdownPDF.Inspect.Reader(data: data)
        }
        guard case .malformed = error else {
            Issue.record("\(table): \(String(describing: error))")
            return
        }
    }

    @Test("Numbers only the structure check reads are reported, not converted")
    func structureOnly() {
        let size = MarkdownPDF.Inspect.Reader.structureIssues(in: Self.file(Parts(size: "1e30")))
        #expect(size.contains { $0.message.contains("/Size is out of range") })
        let count = MarkdownPDF.Inspect.Reader.structureIssues(in: Self.file(Parts(pageCount: "1e30")))
        #expect(count.contains { $0.message.contains("/Count is out of range") })
    }

    @Test("A 32 bit value of a font that the machine integer cannot hold is refused")
    func narrowFontValue() throws {
        // `Int32` stands for `Int` on wasm32.
        #expect(try TrueTypeByteReader.narrowed(0x7FFF_FFFF, to: Int32.self, table: "head") == Int32.max)
        #expect(throws: TrueTypeFontError.self) {
            _ = try TrueTypeByteReader.narrowed(0x8000_0000, to: Int32.self, table: "head")
        }
    }
}
