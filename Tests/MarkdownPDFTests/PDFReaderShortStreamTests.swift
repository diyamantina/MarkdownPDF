import Foundation
@testable import MarkdownPDF
import Testing

/// Compressed streams whose `/Length` leaves out the last byte of the checksum, because that byte is an end of line. Programs that save a file again
/// write such streams; the reader puts the byte back when the checksum proves it, and only then.
@Suite("The reader and a compressed stream that lost its last byte")
struct PDFReaderShortStreamTests {
    typealias Reader = MarkdownPDF.Inspect.Reader

    /// A page whose compressed content ends in `last`. The word on it is made longer until its checksum does.
    private static func packed(endingIn last: UInt8) throws -> (word: String, bytes: [UInt8]) {
        for count in 1 ... 1000 {
            let word = String(repeating: "a", count: count)
            let bytes = [UInt8](PDFDeflate.zlibCompressed(Data("BT /F1 12 Tf 20 250 Td (\(word)) Tj ET".utf8)))
            if bytes.last == last {
                return (word, bytes)
            }
        }
        throw Reader.ReadError.malformed("no word gives a checksum that ends in \(last)")
    }

    /// The file with `body` as the content of its page, under a `/Length` that is the count of `body`.
    private static func file(_ body: [UInt8]) -> Data {
        var file = PDFReaderHostileCorpusTests.File()
        file.page = file.page.replacingOccurrences(of: "/Contents 4 0 R", with: "/Contents [4 0 R 6 0 R]")
        file.content = HandWrittenPDF.stream("")
        file.more = [Array("<< /Length \(body.count) /Filter /FlateDecode >>\nstream\n".utf8) + body + Array("\r\nendstream".utf8)]
        return Data(file.bytes)
    }

    @Test("A last byte of 10 or 13 is put back, the text is read, and the file is still reported", arguments: [0x0A, 0x0D] as [UInt8])
    func isPutBack(last: UInt8) throws {
        let (word, bytes) = try Self.packed(endingIn: last)

        let whole = Self.file(bytes)
        #expect(try Reader(data: whole).pages[0].text == word)
        #expect(Reader.structureIssues(in: whole) == [])

        let short = Self.file(bytes.dropLast())
        #expect(try Reader(data: short).pages[0].text == word)
        #expect(Reader.structureIssues(in: short) == [
            .init(object: 6, message: "its compressed data lacks the last byte, an end of line that its /Length leaves out"),
        ])
    }

    @Test("Another byte that is missing, two of them, and a byte changed in the data are refused as before")
    func nothingElse() throws {
        let other = try Self.packed(endingIn: 0x41).bytes
        let end = try Self.packed(endingIn: 0x0A).bytes
        var changed = Array(end.dropLast())
        changed[changed.count / 2] ^= 0x01

        for body in [other.dropLast(), end.dropLast(2), end.dropLast(4), changed[...]] {
            #expect(throws: Reader.ReadError.malformed("a FlateDecode stream does not inflate")) {
                try Reader(data: Self.file(Array(body)))
            }
        }
    }
}
