import Foundation
@testable import MarkdownPDF
import Testing

/// The corpus of damaged and hostile files, each with the exact error it must end in, written before the reader was run over it
/// (issue 68). The reader is strict: it reads what the engine writes, and everything else is a typed error, never a trap, a loop
/// or memory without bound.
@Suite("The reader meets damaged and hostile files")
struct PDFReaderHostileCorpusTests {
    typealias ReadError = MarkdownPDF.Inspect.Reader.ReadError

    /// A one page file, typed by hand, with the places a case spoils.
    struct File {
        var header = "%PDF-1.4"
        var catalog = "<< /Type /Catalog /Pages 2 0 R >>"
        var pages = "<< /Type /Pages /Kids [3 0 R] /Count 1 >>"
        var page = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>"
        var content = "<< /Length 32 >>\nstream\nBT /F1 12 Tf 20 250 Td (A) Tj ET\nendstream"
        var font = "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
        /// Objects 6 and up.
        var more: [[UInt8]] = []
        var trailer = ""
        var start: String?

        var bytes: [UInt8] {
            let objects = [catalog, pages, page, content, font].map { Array($0.utf8) } + more
            var file = Array("\(header)\n".utf8)
            var offsets: [Int] = []
            for (index, object) in objects.enumerated() {
                offsets.append(file.count)
                file += Array("\(index + 1) 0 obj\n".utf8) + object + Array("\nendobj\n".utf8)
            }
            let table = file.count
            var tail = "xref\n0 \(offsets.count + 1)\n0000000000 65535 f \n"
            for offset in offsets {
                tail += String(repeating: "0", count: 10 - String(offset).count) + "\(offset) 00000 n \n"
            }
            tail += "trailer\n<< /Size \(offsets.count + 1) /Root 1 0 R \(trailer) >>\nstartxref\n\(start ?? String(table))\n%%EOF\n"
            return file + Array(tail.utf8)
        }
    }

    private static func stream(_ body: String, _ members: String = "") -> String {
        "<< /Length \(body.utf8.count) \(members) >>\nstream\n\(body)\nendstream"
    }

    private static func compressed(_ body: [UInt8]) -> [UInt8] {
        let packed = [UInt8](PDFDeflate.zlibCompressed(Data(body)))
        return Array("<< /Length \(packed.count) /Filter /FlateDecode >>\nstream\n".utf8) + packed + Array("\nendstream".utf8)
    }

    private static func mapped(_ map: String) -> File {
        var file = File()
        file.font = "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /ToUnicode 6 0 R >>"
        file.more = [Array(stream(map).utf8)]
        return file
    }

    private static func annotated(_ annotation: String) -> File {
        var file = File()
        file.page = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Contents 4 0 R /Annots [6 0 R] >>"
        file.content = stream("")
        file.more = [Array(annotation.utf8)]
        return file
    }

    private static func changed(_ change: (inout File) -> Void) -> [UInt8] {
        var file = File()
        change(&file)
        return file.bytes
    }

    /// A small file may name 262144 character codes and 64 more for each of its bytes.
    private static func tooManyCodes(_ name: String, _ bytes: [UInt8]) -> (name: String, bytes: [UInt8], error: ReadError) {
        (name, bytes, .malformed("the fonts of the file name more than \(262_144 + 64 * bytes.count) character codes"))
    }

    private static let cases: [(name: String, bytes: [UInt8], error: ReadError)] = [
        ("empty", [], .malformed("the file does not start with %PDF-")),
        ("not a PDF", Array("hello".utf8), .malformed("the file does not start with %PDF-")),
        ("only a header", Array("%PDF-1.4\n".utf8), .malformed("the file has no startxref")),
        ("cut after startxref", Array("%PDF-1.4\nstartxref\n".utf8), .malformed("the file ends inside an object")),
        ("startxref outside the file", changed { $0.start = "999999" }, .malformed("a cross-reference offset points nowhere")),
        ("startxref at an object", changed { $0.start = "9" }, .unsupported("a cross-reference stream")),
        ("encrypted", changed { $0.trailer = "/Encrypt 6 0 R" }, .unsupported("an encrypted file")),
        ("page tree loops", changed { $0.pages = "<< /Type /Pages /Kids [2 0 R] /Count 1 >>" }, .malformed("the page tree loops")),
        (
            "outline loops",
            changed {
                $0.catalog = "<< /Type /Catalog /Pages 2 0 R /Outlines << /First 6 0 R >> >>"
                $0.more = [Array("<< /Title (a) /Next 6 0 R >>".utf8)]
            },
            .malformed("the outline loops"),
        ),
        ("an object that is itself", changed { $0.catalog = "1 0 R" }, .malformed("object 1 cannot be reached")),
        (
            "a length that is its own stream",
            changed { $0.content = "<< /Length 4 0 R >>\nstream\nq\nendstream" },
            .malformed("the length of object 4 cannot be reached"),
        ),
        (
            "nesting without end",
            changed { $0.font = String(repeating: "[", count: 100_000) },
            .malformed("arrays and dictionaries nest deeper than 64 levels"),
        ),
        ("an array not closed", changed { $0.font = "[1 2" }, .malformed("unexpected 'endobj' where an object should be")),
        ("a filter the reader lacks", changed { $0.content = stream("x", "/Filter /LZWDecode") }, .unsupported("the stream filter LZWDecode")),
        ("compressed bytes that are not", changed { $0.content = stream("garbage!", "/Filter /FlateDecode") }, .malformed("a FlateDecode stream does not inflate")),
        (
            "a link with a structure key no integer holds",
            annotated("<< /Subtype /Link /Rect [0 0 1 1] /A << /URI (u) >> /StructParent 1e30 >>").bytes,
            .malformed("a link /StructParent is out of range"),
        ),
        tooManyCodes(
            "a character map that names every code again and again",
            mapped("\(String(repeating: "<0000> <FFFF> <0041> ", count: 100))endbfrange").bytes,
        ),
        (
            "a character map target without end",
            mapped("<00> <01> <\(String(repeating: "0041", count: 257))> endbfrange").bytes,
            .malformed("a character map target is longer than 512 bytes"),
        ),
        tooManyCodes(
            "a width table that names every code again and again",
            changed {
                let ranges = String(repeating: "0 65535 500 ", count: 100)
                $0.font = "<< /Type /Font /Subtype /Type0 /BaseFont /X /DescendantFonts [<< /W [\(ranges)] >>] >>"
            },
        ),
    ]

    @Test("The unchanged file reads")
    func control() throws {
        let document = try MarkdownPDF.Inspect.Reader(data: Data(File().bytes))
        #expect(document.pages.map(\.lines) == [["A"]])
        #expect(MarkdownPDF.Inspect.Reader.structureIssues(in: Data(File().bytes)).isEmpty)
    }

    @Test("Every case is run")
    func everyCase() {
        #expect(Self.cases.count == 19)
    }

    @Test("A damaged file ends in its error", arguments: 0 ..< 19)
    func refused(index: Int) {
        let (name, bytes, expected) = Self.cases[index]
        let error = #expect(throws: ReadError.self, "\(name)") {
            _ = try MarkdownPDF.Inspect.Reader(data: Data(bytes))
        }
        #expect(error == expected, "\(name)")
        #expect(!MarkdownPDF.Inspect.Reader.structureIssues(in: Data(bytes)).isEmpty, "\(name)")
    }

    @Test("Every beginning of a file ends in an error, never a trap")
    func truncated() {
        let whole = File().bytes
        for length in 0 ..< whole.count - 7 {
            #expect(throws: ReadError.self, "the first \(length) bytes") {
                _ = try MarkdownPDF.Inspect.Reader(data: Data(whole.prefix(length)))
            }
        }
    }

    @Test("The bounds grow with the size of the file, up to a ceiling")
    func boundsPerByte() {
        let small = PDFReadObjects.Limits(inputBytes: 1000)
        #expect(small.decodedBytes == 16_777_216 + 2_048_000)
        #expect(small.namedCodes == 262_144 + 64000)
        #expect(small.parsedBytes == 16_777_216 + 64000)
        #expect(small.streamBytes == 268_435_456)
        let huge = PDFReadObjects.Limits(inputBytes: Int.max)
        #expect(huge.decodedBytes == 1_073_741_824)
        #expect(huge.namedCodes == 4_194_304)
        #expect(huge.parsedBytes == Int.max)
    }

    @Test("A large object that every page asks for again is bounded")
    func sharedObject() {
        var file = File()
        let kids = String(repeating: "3 0 R ", count: 1)
        let pages = (0 ..< 50).map { "\(7 + $0) 0 R" }.joined(separator: " ")
        file.pages = "<< /Type /Pages /Kids [\(kids)\(pages)] /Count 51 >>"
        file.page = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Resources 6 0 R >>"
        let resources = "<< /Note (\(String(repeating: "x", count: 10000))) >>"
        file.more = [Array(resources.utf8)] + (0 ..< 50).map { _ in Array(file.page.utf8) }
        let data = Data(file.bytes)

        #expect(throws: ReadError.malformed("the objects of the file are read over more than 100000 bytes")) {
            _ = try MarkdownPDF.Inspect.Reader(data: data, limits: PDFReadObjects.Limits(parsedBytes: 100_000))
        }
        #expect(throws: Never.self) { _ = try MarkdownPDF.Inspect.Reader(data: data) }
    }

    @Test("Marked content has a depth limit, so that each string it shows is not searched through all of it")
    func markedContentDepth() {
        var file = File()
        file.content = Self.stream(String(repeating: "/P BMC ", count: 257))
        let data = Data(file.bytes)

        #expect(throws: ReadError.malformed("marked content nests deeper than 256 levels")) {
            _ = try MarkdownPDF.Inspect.Reader(data: data)
        }
        file.content = Self.stream(String(repeating: "/P BMC ", count: 256))
        #expect(throws: Never.self) { _ = try MarkdownPDF.Inspect.Reader(data: Data(file.bytes)) }
    }

    @Test("A stream that inflates past the bound is refused, and so are streams that do so together")
    func bombs() {
        var file = File()
        file.content = Self.stream("")
        file.page = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Contents [6 0 R 6 0 R 6 0 R] >>"
        file.more = [Self.compressed([UInt8](repeating: 0x20, count: 100_000))]
        let bytes = file.bytes

        #expect(throws: ReadError.malformed("a stream decodes to more than 1000 bytes")) {
            _ = try MarkdownPDF.Inspect.Reader(data: Data(bytes), limits: PDFReadObjects.Limits(streamBytes: 1000))
        }
        #expect(throws: ReadError.malformed("the streams of the file decode to more than 250000 bytes")) {
            _ = try MarkdownPDF.Inspect.Reader(data: Data(bytes), limits: PDFReadObjects.Limits(decodedBytes: 250_000))
        }
        #expect(throws: Never.self) {
            _ = try MarkdownPDF.Inspect.Reader(data: Data(bytes), limits: PDFReadObjects.Limits(streamBytes: 100_000, decodedBytes: 300_000))
        }
    }
}
