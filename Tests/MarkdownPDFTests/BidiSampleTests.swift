import Foundation
@testable import MarkdownPDF
import Testing

/// A part of the two conformance files of the Unicode Bidirectional Algorithm that runs with every test run.
///
/// The whole files are 14 MB and stay outside, see ``BidiConformanceTests``. For each of the faults planted in the rules, one at a time, the
/// sample holds lines that came out wrong with it. `Knowledge/right-to-left-text.md` names the faults.
@Suite("Order of mixed lines: a sample of the conformance files")
struct BidiSampleTests {
    private typealias Levels = MarkdownPDF.Bidi.Levels

    /// The classes by the short names of the Unicode Character Database.
    static let classes: [Substring: MarkdownPDF.Bidi.Class] = [
        "L": .leftToRight, "R": .rightToLeft, "AL": .arabicLetter, "EN": .europeanNumber, "ES": .europeanSeparator, "ET": .europeanTerminator,
        "AN": .arabicNumber, "CS": .commonSeparator, "NSM": .nonspacingMark, "BN": .boundaryNeutral, "B": .paragraphSeparator, "S": .segmentSeparator,
        "WS": .whitespace, "ON": .otherNeutral, "LRE": .leftToRightEmbedding, "LRO": .leftToRightOverride, "RLE": .rightToLeftEmbedding,
        "RLO": .rightToLeftOverride, "PDF": .popDirectionalFormat, "LRI": .leftToRightIsolate, "RLI": .rightToLeftIsolate, "FSI": .firstStrongIsolate,
        "PDI": .popDirectionalIsolate,
    ]

    private struct Case: CustomTestStringConvertible {
        let line: Substring
        let isOfClasses: Bool

        var testDescription: String {
            String(line)
        }
    }

    private static func cases() throws -> [Case] {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/bidi-sample.txt")
        var isOfClasses = false
        var cases: [Case] = []
        for line in try String(contentsOf: file, encoding: .utf8).split(separator: "\n") where !line.hasPrefix("#") {
            if line.hasPrefix("@") {
                isOfClasses = line == "@classes"
            } else {
                cases.append(Case(line: line, isOfClasses: isOfClasses))
            }
        }
        return cases
    }

    @Test("every line of the sample")
    func sample() throws {
        let cases = try Self.cases()
        #expect(cases.count == 73)
        for test in cases {
            let fields = test.line.split(separator: ";", omittingEmptySubsequences: false)
            try #require(fields.count == 5, "\(test.line)")
            let direction = fields[1] == "2" ? nil : UInt8(fields[1])
            let parts = fields[0].split(separator: " ")
            let result = if test.isOfClasses {
                try Levels(classes: parts.map { try #require(Self.classes[$0]) }, direction: direction)
            } else {
                try Levels(parts.map { try #require(UInt32($0, radix: 16).flatMap(UnicodeScalar.init)) }, direction: direction)
            }
            #expect(fields[2].isEmpty || result.base == UInt8(fields[2]), "\(test.line)")
            #expect(result.levels == fields[3].split(separator: " ").map { UInt8($0) }, "\(test.line)")
            #expect(result.visualOrder == fields[4].split(separator: " ").compactMap { Int($0) }, "\(test.line)")
        }
    }
}
