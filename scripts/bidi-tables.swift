// Writes Sources/MarkdownPDF/MarkdownPDF.Bidi.Tables.swift from three files of the Unicode Character Database.
//
// usage: swift scripts/bidi-tables.swift FOLDER > Sources/MarkdownPDF/MarkdownPDF.Bidi.Tables.swift
//
// FOLDER holds DerivedBidiClass.txt, BidiBrackets.txt and BidiMirroring.txt of one release, from
// https://www.unicode.org/Public/<release>/ucd/ (the first one in its folder `extracted`).

import Foundation

struct Failure: Error, CustomStringConvertible {
    let description: String
}

func lines(_ name: String) throws -> [Substring] {
    let folder = URL(fileURLWithPath: CommandLine.arguments[1])
    return try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8).split(separator: "\n")
}

func fields(_ line: Substring) -> [String] {
    line.prefix { $0 != "#" }.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
}

func range(_ text: String) throws -> ClosedRange<Int> {
    let ends = text.components(separatedBy: "..").compactMap { Int($0, radix: 16) }
    guard let first = ends.first, let last = ends.last else {
        throw Failure(description: "no range: \(text)")
    }
    return first ... last
}

let names = [
    "L": "leftToRight", "R": "rightToLeft", "AL": "arabicLetter", "EN": "europeanNumber", "ES": "europeanSeparator", "ET": "europeanTerminator",
    "AN": "arabicNumber", "CS": "commonSeparator", "NSM": "nonspacingMark", "BN": "boundaryNeutral", "B": "paragraphSeparator", "S": "segmentSeparator",
    "WS": "whitespace", "ON": "otherNeutral", "LRE": "leftToRightEmbedding", "LRO": "leftToRightOverride", "RLE": "rightToLeftEmbedding",
    "RLO": "rightToLeftOverride", "PDF": "popDirectionalFormat", "LRI": "leftToRightIsolate", "RLI": "rightToLeftIsolate", "FSI": "firstStrongIsolate",
    "PDI": "popDirectionalIsolate",
]
/// The classes of scalars without one of their own: the file gives these in lines of comments, with long names, the later line before the earlier.
let missing = ["Left_To_Right": "L", "Right_To_Left": "R", "Arabic_Letter": "AL", "European_Terminator": "ET"]

func classes() throws -> [(start: Int, name: String)] {
    var classes = [String](repeating: "L", count: 0x110000)
    let all = try lines("DerivedBidiClass.txt")
    for line in all where line.hasPrefix("# @missing: ") {
        let parts = line.dropFirst("# @missing: ".count).components(separatedBy: "; ")
        guard parts.count == 2, let name = missing[parts[1]] else {
            throw Failure(description: "not understood: \(line)")
        }
        for value in try range(parts[0]) {
            classes[value] = name
        }
    }
    for line in all {
        let parts = fields(line)
        if parts.count == 2 {
            for value in try range(parts[0]) {
                classes[value] = parts[1]
            }
        }
    }
    var ranges: [(start: Int, name: String)] = []
    for (value, name) in classes.enumerated() where ranges.last?.name != name {
        ranges.append((value, name))
    }
    return ranges
}

func pairs(_ file: String) throws -> [(Int, Int, String)] {
    try lines(file).map(fields).filter { $0.count >= 2 }.map { parts in
        guard let first = Int(parts[0], radix: 16), let second = Int(parts[1], radix: 16) else {
            throw Failure(description: "no pair: \(parts)")
        }
        return (first, second, parts.count > 2 ? parts[2] : "")
    }
}

func hex(_ value: Int) -> String {
    let digits = String(value, radix: 16, uppercase: true)
    return "0x" + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
}

/// The entries in lines of at most 150 characters.
func table(_ entries: [String]) -> String {
    var lines = [""]
    for entry in entries {
        if lines[lines.count - 1].count + entry.count > 135 {
            lines.append("")
        }
        lines[lines.count - 1] += (lines[lines.count - 1].isEmpty ? "" : " ") + entry + ","
    }
    return lines.map { "            " + $0 }.joined(separator: "\n")
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: swift scripts/bidi-tables.swift FOLDER\n".utf8))
    exit(2)
}

guard let release = try lines("DerivedBidiClass.txt").first?.split(separator: "-").last?.dropLast(4),
      try lines("BidiBrackets.txt").first?.contains(release) == true, try lines("BidiMirroring.txt").first?.contains(release) == true
else {
    throw Failure(description: "the three files are not of one release")
}

let ranges = try classes()
let brackets = try pairs("BidiBrackets.txt")
let mirrored = try pairs("BidiMirroring.txt")

print("""
// Written by scripts/bidi-tables.swift from the Unicode Character Database \(release): DerivedBidiClass.txt, BidiBrackets.txt and
// BidiMirroring.txt. Not to be edited by hand. The data is under the Unicode License v3, which stands in Docs/unicode-license.txt.

extension MarkdownPDF.Bidi {
    enum Tables {
        /// Where each class begins; it holds up to the next entry. \(ranges.count) entries.
        static let classes: [(start: UInt32, class: Class)] = [
\(table(ranges.map { "(\(hex($0.start)), .\(names[$0.name] ?? $0.name))" }))
        ]

        /// The closing bracket of each opening one. \(brackets.filter { $0.2 == "o" }.count) entries.
        static let closingBrackets: [UInt32: UInt32] = [
\(table(brackets.filter { $0.2 == "o" }.map { "\(hex($0.0)): \(hex($0.1))" }))
        ]

        /// The scalar whose glyph is the mirror image of another's. \(mirrored.count) entries.
        static let mirrored: [UInt32: UInt32] = [
\(table(mirrored.map { "\(hex($0.0)): \(hex($0.1))" }))
        ]
    }
}
""")
