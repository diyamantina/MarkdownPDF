import Foundation
@testable import MarkdownPDF
import Testing

/// The two conformance files of the Unicode Bidirectional Algorithm, every case.
///
/// They are 14 MB and not in the repository. `BIDI_CONFORMANCE` names a folder with `BidiTest.txt` and `BidiCharacterTest.txt` of the release the
/// tables were made from, see `Knowledge/right-to-left-text.md`.
@Suite(
    "Order of mixed lines: the conformance files",
    .enabled(if: ProcessInfo.processInfo.environment["BIDI_CONFORMANCE"] != nil, "BIDI_CONFORMANCE names no folder"),
)
struct BidiConformanceTests {
    private typealias Levels = MarkdownPDF.Bidi.Levels

    private func lines(_ name: String) throws -> [Substring] {
        let folder = try #require(ProcessInfo.processInfo.environment["BIDI_CONFORMANCE"])
        let text = try String(contentsOfFile: folder + "/" + name, encoding: .utf8)
        #expect(text.prefix(60).contains("17.0.0"))
        return text.split(separator: "\n").filter { !$0.hasPrefix("#") }
    }

    private func levels(_ text: some StringProtocol) -> [UInt8?] {
        text.split(separator: " ").map { UInt8($0) }
    }

    private func numbers(_ text: some StringProtocol) -> [Int] {
        text.split(separator: " ").compactMap { Int($0) }
    }

    @Test("every line of characters")
    func characters() throws {
        var passed = 0
        var failed: [Substring] = []
        for line in try lines("BidiCharacterTest.txt") {
            let fields = line.split(separator: ";", omittingEmptySubsequences: false)
            let scalars = fields[0].split(separator: " ").compactMap { UInt32($0, radix: 16).flatMap(UnicodeScalar.init) }
            let result = Levels(scalars, direction: fields[1] == "2" ? nil : UInt8(fields[1]))
            if result.base == UInt8(fields[2]), result.levels == levels(fields[3]), result.visualOrder == numbers(fields[4]) {
                passed += 1
            } else {
                failed.append(line)
            }
        }
        #expect(failed.prefix(10) == [])
        #expect(passed == 91707)
        print("BidiCharacterTest: \(passed) passed, \(failed.count) failed, 0 left out")
    }

    @Test("every sequence of classes")
    func classes() throws {
        let names: [Substring: MarkdownPDF.Bidi.Class] = [
            "L": .leftToRight, "R": .rightToLeft, "AL": .arabicLetter, "EN": .europeanNumber, "ES": .europeanSeparator, "ET": .europeanTerminator,
            "AN": .arabicNumber, "CS": .commonSeparator, "NSM": .nonspacingMark, "BN": .boundaryNeutral, "B": .paragraphSeparator, "S": .segmentSeparator,
            "WS": .whitespace, "ON": .otherNeutral, "LRE": .leftToRightEmbedding, "LRO": .leftToRightOverride, "RLE": .rightToLeftEmbedding,
            "RLO": .rightToLeftOverride, "PDF": .popDirectionalFormat, "LRI": .leftToRightIsolate, "RLI": .rightToLeftIsolate, "FSI": .firstStrongIsolate,
            "PDI": .popDirectionalIsolate,
        ]
        var passed = 0
        var failed: [String] = []
        var expected: (levels: [UInt8?], order: [Int]) = ([], [])
        for line in try lines("BidiTest.txt") {
            if line.hasPrefix("@Levels:") {
                expected.levels = levels(line.dropFirst(8).trimmingCharacters(in: .whitespaces))
            } else if line.hasPrefix("@Reorder:") {
                expected.order = numbers(line.dropFirst(9).trimmingCharacters(in: .whitespaces))
            } else if !line.hasPrefix("@") {
                let fields = line.split(separator: ";")
                let classes = try fields[0].split(separator: " ").map { try #require(names[$0]) }
                let set = try #require(Int(fields[1].trimmingCharacters(in: .whitespaces)))
                for (bit, direction) in [(1, nil), (2, 0), (4, 1)] as [(Int, UInt8?)] where set & bit != 0 {
                    let result = Levels(classes: classes, direction: direction)
                    if result.levels == expected.levels, result.visualOrder == expected.order {
                        passed += 1
                    } else {
                        failed.append("\(line) \(bit)")
                    }
                }
            }
        }
        #expect(failed.prefix(10) == [])
        #expect(passed == 770_241)
        print("BidiTest: \(passed) passed, \(failed.count) failed, 0 left out")
    }
}
