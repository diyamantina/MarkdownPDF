import Foundation
@testable import MarkdownPDF

/// Holds the `/W` widths of every embedded font to the font program inside the same file.
///
/// The object syntax is read by the library's reader. The widths are read from the program's own `hmtx` table by the few
/// lines below, which share nothing with the writer or its font parser.
enum PDFFontWidthCheck {
    struct Result: Equatable {
        /// The subset font names, in object order.
        var names: [String] = []
        /// How many widths were compared.
        var compared = 0
        var issues: [String] = []
    }

    static func check(_ data: Data) throws -> Result {
        let store = try PDFReadObjects(bytes: Array(data))
        var result = Result()
        for number in store.offsets.keys.sorted() {
            guard let font = try store.resolve(.reference(number)).dictionary,
                  let subtype = font["Subtype"]?.name, subtype == "CIDFontType2" || subtype == "CIDFontType0"
            else {
                continue
            }
            let name = font["BaseFont"]?.name ?? ""
            result.names.append(name)
            let descriptor = try store.dictionary(font["FontDescriptor"], what: "a font descriptor")
            guard let file = descriptor["FontFile2"] ?? descriptor["FontFile3"] else {
                result.issues.append("\(name): no font program is embedded")
                continue
            }
            let bytes = try store.streamData(file)
            let program = Program(bytes)
            // A bare CFF program has no sfnt tables: its widths are in its charstrings.
            let bare = program == nil ? CFF(bytes) : nil
            guard program != nil || bare != nil else {
                // Neither form. Said, not passed.
                result.issues.append("\(name): unsupported, no widths can be read from the program")
                continue
            }
            var glyphs: [UInt8] = []
            if case .stream = try store.resolve(font["CIDToGIDMap"]) {
                glyphs = try store.streamData(font["CIDToGIDMap"])
            }
            let entries = try store.resolve(font["W"]).array ?? []
            // The writer's form of `/W`: a first CID, then the widths from there on.
            var index = 0
            while index + 1 < entries.count {
                let first = try store.resolve(entries[index]).integer("a /W start") ?? 0
                for (offset, entry) in try (store.resolve(entries[index + 1]).array ?? []).enumerated() {
                    let cid = first + offset
                    let glyph = glyphs.isEmpty ? cid : (cid * 2 + 1 < glyphs.count ? Int(glyphs[cid * 2]) << 8 | Int(glyphs[cid * 2 + 1]) : 0)
                    let written = try store.resolve(entry).integer("a /W width") ?? -1
                    // In a bare program the CID picks the glyph through the charset.
                    let own = program?.width(of: glyph) ?? bare?.width(ofCID: cid) ?? -1
                    result.compared += 1
                    if written != own {
                        result.issues.append("\(name): CID \(cid) is written \(written) wide, the font says \(own)")
                    }
                }
                index += 2
            }
        }
        return result
    }

    /// The advance widths of an sfnt program, in the 1000 units of a PDF.
    private struct Program {
        private let bytes: [UInt8]
        private let unitsPerEm: Int
        private let metrics: Int
        private let hmtx: Int

        init?(_ bytes: [UInt8]) {
            func number(_ at: Int, _ count: Int) -> Int? {
                at >= 0 && at + count <= bytes.count ? bytes[at ..< at + count].reduce(0) { $0 << 8 | Int($1) } : nil
            }
            var tables: [String: Int] = [:]
            for table in 0 ..< (number(4, 2) ?? 0) {
                let record = 12 + table * 16
                guard record + 16 <= bytes.count, let offset = number(record + 8, 4) else {
                    return nil
                }
                tables[String(decoding: bytes[record ..< record + 4], as: UTF8.self)] = offset
            }
            guard let head = tables["head"], let hhea = tables["hhea"], let hmtx = tables["hmtx"],
                  let unitsPerEm = number(head + 18, 2), unitsPerEm > 0,
                  let metrics = number(hhea + 34, 2), metrics > 0, hmtx + metrics * 4 <= bytes.count
            else {
                return nil
            }
            self.bytes = bytes
            self.unitsPerEm = unitsPerEm
            self.metrics = metrics
            self.hmtx = hmtx
        }

        /// A glyph past the last metric has the last metric's width.
        func width(of glyph: Int) -> Int {
            let at = hmtx + min(max(glyph, 0), metrics - 1) * 4
            let advance = Int(bytes[at]) << 8 | Int(bytes[at + 1])
            return Int((Double(advance) * 1000 / Double(unitsPerEm)).rounded())
        }
    }
}
