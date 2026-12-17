import Foundation
@testable import MarkdownPDF

/// Holds the glyphs of every embedded font subset to the glyphs the pages show with it: each shown code has its glyph in
/// the program, and the program holds no glyph nothing shows, apart from `.notdef` and the parts of composite glyphs.
///
/// The shown codes are read from the page content streams and the glyphs from the program's own tables, neither through
/// the writer's code.
enum PDFSubsetGlyphCheck {
    struct Result: Equatable {
        /// How many shown codes were looked up.
        var shown = 0
        var issues: [String] = []
    }

    static func check(_ data: Data) throws -> Result {
        let store = try PDFReadObjects(bytes: Array(data))
        var shown: [Int: Set<Int>] = [:]
        var result = Result()
        for number in store.offsets.keys.sorted() {
            guard let page = try store.resolve(.reference(number)).dictionary, page["Type"]?.name == "Page" else {
                continue
            }
            let resources = try store.resolve(page["Resources"]).dictionary ?? [:]
            let fonts = try store.resolve(resources["Font"]).dictionary ?? [:]
            let contents = try store.resolve(page["Contents"]).array ?? page["Contents"].map { [$0] } ?? []
            for content in contents {
                for (resource, codes) in try codes(in: store.streamData(content)) {
                    if case let .reference(font)? = fonts[resource] {
                        shown[font, default: []].formUnion(codes)
                    }
                }
            }
        }
        for (number, codes) in shown.sorted(by: { $0.key < $1.key }) {
            let font = try store.dictionary(.reference(number), what: "a font")
            // Only a composite font has a subset of its own.
            guard font["Subtype"]?.name == "Type0" else {
                continue
            }
            let descendants = try store.resolve(font["DescendantFonts"]).array ?? []
            let descendant = try store.dictionary(descendants.first, what: "a descendant font")
            let descriptor = try store.dictionary(descendant["FontDescriptor"], what: "a font descriptor")
            let name = descendant["BaseFont"]?.name ?? ""
            result.shown += codes.count
            guard let file = descriptor["FontFile2"] ?? descriptor["FontFile3"] else {
                result.issues.append("\(name): no font program is embedded")
                continue
            }
            let bytes = try store.streamData(file)
            if let bare = PDFFontWidthCheck.CFF(bytes) {
                let held = Set(bare.glyphs.keys)
                let missing = codes.subtracting(held).sorted()
                let extra = held.subtracting(codes).subtracting([0]).sorted()
                if !missing.isEmpty {
                    result.issues.append("\(name): the pages show CIDs the program lacks: \(missing)")
                }
                if !extra.isEmpty {
                    result.issues.append("\(name): the program holds CIDs nothing shows: \(extra)")
                }
                continue
            }
            var map: [UInt8] = []
            if case .stream = try store.resolve(descendant["CIDToGIDMap"]) {
                map = try store.streamData(descendant["CIDToGIDMap"])
            }
            let used = Set(codes.map { code in
                map.isEmpty ? code : (code * 2 + 1 < map.count ? Int(map[code * 2]) << 8 | Int(map[code * 2 + 1]) : 0)
            })
            guard let outlines = Outlines(bytes) else {
                // A name-keyed CFF the subsetter refuses goes out whole, in its sfnt. Its name may not claim a subset.
                if name.contains("+") {
                    result.issues.append("\(name): the name claims a subset, the program is whole")
                }
                continue
            }
            if let outside = used.max(), outside >= outlines.count {
                result.issues.append("\(name): glyph \(outside) is shown, the program holds \(outlines.count)")
                continue
            }
            // PDF 32000-1, 9.9 names the tables of a TrueType program under a CIDFont.
            let unnamed = outlines.tables.subtracting(["head", "hhea", "loca", "maxp", "cvt ", "prep", "glyf", "hmtx", "fpgm"]).sorted()
            if !unnamed.isEmpty {
                result.issues.append("\(name): the program holds tables a PDF has no use for: \(unnamed)")
            }
            let needed = outlines.closure(of: used.union([0]))
            let extra = (0 ..< outlines.count).filter { outlines.hasOutline($0) && !needed.contains($0) }
            if !extra.isEmpty {
                result.issues.append("\(name): the program holds outlines nothing shows: glyphs \(extra)")
            }
        }
        return result
    }

    /// The two byte codes shown under each font name: the hex strings of `Tj` and `TJ`.
    private static func codes(in content: [UInt8]) -> [String: [Int]] {
        var result: [String: [Int]] = [:]
        var font = ""
        var name = ""
        var pending: [Int] = []
        let tokens = String(decoding: content, as: UTF8.self)
            .replacingOccurrences(of: "[", with: " [ ")
            .replacingOccurrences(of: "]", with: " ] ")
            .replacingOccurrences(of: ">", with: "> ")
            .split(whereSeparator: \.isWhitespace)
        for token in tokens {
            if token.hasPrefix("/") {
                name = String(token.dropFirst())
            } else if token == "Tf" {
                font = name
            } else if token.hasPrefix("<"), !token.hasPrefix("<<"), token.hasSuffix(">") {
                let hex = Array(token.dropFirst().dropLast())
                pending += stride(from: 0, to: hex.count - 3, by: 4).compactMap { Int(String(hex[$0 ..< $0 + 4]), radix: 16) }
            } else if token == "Tj" || token == "TJ" {
                result[font, default: []] += pending
                pending = []
            } else if token == "BDC" || token == "DP" {
                // A hex string of a property list is text for a reader, not glyphs shown.
                pending = []
            }
        }
        return result
    }

    /// The `loca` and `glyf` tables of an sfnt program.
    private struct Outlines {
        private let bytes: [UInt8]
        private let offsets: [Int]
        private let glyf: Int
        let tables: Set<String>

        var count: Int {
            offsets.count - 1
        }

        init?(_ bytes: [UInt8]) {
            func number(_ at: Int, _ length: Int) -> Int? {
                at >= 0 && at + length <= bytes.count ? bytes[at ..< at + length].reduce(0) { $0 << 8 | Int($1) } : nil
            }
            var tables: [String: Int] = [:]
            for table in 0 ..< (number(4, 2) ?? 0) {
                let record = 12 + table * 16
                guard record + 16 <= bytes.count, let offset = number(record + 8, 4) else {
                    return nil
                }
                tables[String(decoding: bytes[record ..< record + 4], as: UTF8.self)] = offset
            }
            guard let head = tables["head"], let maxp = tables["maxp"], let loca = tables["loca"], let glyf = tables["glyf"],
                  let format = number(head + 50, 2), let glyphs = number(maxp + 4, 2)
            else {
                return nil
            }
            let width = format == 0 ? 2 : 4
            let offsets = (0 ... glyphs).compactMap { number(loca + $0 * width, width).map { format == 0 ? $0 * 2 : $0 } }
            guard offsets.count == glyphs + 1 else {
                return nil
            }
            self.bytes = bytes
            self.offsets = offsets
            self.glyf = glyf
            self.tables = Set(tables.keys)
        }

        func hasOutline(_ glyph: Int) -> Bool {
            offsets[glyph + 1] > offsets[glyph]
        }

        /// The glyphs and every glyph a composite among them is made of.
        func closure(of glyphs: Set<Int>) -> Set<Int> {
            var result: Set<Int> = []
            var pending = Array(glyphs)
            while let glyph = pending.popLast() {
                if glyph < count, result.insert(glyph).inserted {
                    pending += components(of: glyph)
                }
            }
            return result
        }

        private func components(of glyph: Int) -> [Int] {
            func word(_ at: Int) -> Int {
                at + 1 < bytes.count ? Int(bytes[at]) << 8 | Int(bytes[at + 1]) : 0
            }
            let start = glyf + offsets[glyph]
            // A negative contour count marks a composite.
            guard hasOutline(glyph), word(start) >= 0x8000 else {
                return []
            }
            var result: [Int] = []
            var at = start + 10
            var more = true
            while more, at + 3 < bytes.count {
                let flags = word(at)
                result.append(word(at + 2))
                at += 4 + (flags & 0x1 != 0 ? 4 : 2)
                at += flags & 0x8 != 0 ? 2 : flags & 0x40 != 0 ? 4 : flags & 0x80 != 0 ? 8 : 0
                more = flags & 0x20 != 0
            }
            return result
        }
    }
}
