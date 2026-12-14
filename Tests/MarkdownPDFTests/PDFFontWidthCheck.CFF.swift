extension PDFFontWidthCheck {
    /// A bare CID-keyed CFF program, read from its own bytes for the glyphs it holds and their widths. It shares nothing
    /// with the writer's CFF parser. It reads what the writer's subsets use: desubroutinized charstrings.
    struct CFF {
        /// The glyph of each CID the program holds.
        private(set) var glyphs: [Int: Int] = [:]
        /// The bytes of each glyph's charstring.
        private(set) var charStrings: [[UInt8]] = []
        private var widths: [Int] = []

        /// The advance of the glyph of a CID in the 1000 units of a PDF, or nil when the program holds no such CID.
        func width(ofCID cid: Int) -> Int? {
            glyphs[cid].map { widths[$0] }
        }

        init?(_ bytes: [UInt8]) {
            var reader = Reader(bytes: bytes)
            // A bare program starts with its major version, 1. A whole OpenType font starts with `OTTO`.
            guard bytes.count > 4, bytes[0] == 1, let top = reader.topDictionary(), let strings = top[17]?.first,
                  let charset = top[15]?.first, let array = top[1236]?.first, let select = top[1237]?.first
            else {
                return nil
            }
            reader.at = Int(strings)
            guard let charStrings = reader.index() else {
                return nil
            }
            self.charStrings = charStrings
            reader.at = Int(array)
            guard let fonts = reader.index() else {
                return nil
            }
            let metrics: [(default: Double, nominal: Double)] = fonts.map { font in
                let entry = Reader.dictionary(font)[18] ?? []
                guard entry.count == 2 else {
                    return (0, 0)
                }
                let start = Int(entry[1])
                let own = Reader.dictionary(Array(bytes[start ..< min(bytes.count, start + Int(entry[0]))]))
                return (own[20]?.first ?? 0, own[21]?.first ?? 0)
            }
            guard let selected = reader.fontSelection(at: Int(select), count: charStrings.count),
                  let cids = reader.charset(at: Int(charset), count: charStrings.count)
            else {
                return nil
            }
            let scale = (top[1207]?.first ?? 0.001) * 1000
            for (glyph, charString) in charStrings.enumerated() {
                guard selected[glyph] < metrics.count else {
                    return nil
                }
                let metric = metrics[selected[glyph]]
                let own = Reader.width(of: charString).map { metric.nominal + $0 } ?? metric.default
                widths.append(Int((own * scale).rounded()))
                glyphs[cids[glyph]] = glyph
            }
        }
    }
}

extension PDFFontWidthCheck.CFF {
    private struct Reader {
        let bytes: [UInt8]
        var at = 0

        mutating func number(_ count: Int) -> Int? {
            guard at >= 0, at + count <= bytes.count else {
                return nil
            }
            defer {
                at += count
            }
            return bytes[at ..< at + count].reduce(0) { $0 << 8 | Int($1) }
        }

        mutating func index() -> [[UInt8]]? {
            guard let count = number(2) else {
                return nil
            }
            guard count > 0 else {
                return []
            }
            guard let size = number(1) else {
                return nil
            }
            var offsets: [Int] = []
            for _ in 0 ... count {
                guard let offset = number(size) else {
                    return nil
                }
                offsets.append(offset)
            }
            let base = at - 1
            var entries: [[UInt8]] = []
            for entry in 0 ..< count {
                // Offsets count from 1: the byte before the data is offset 0.
                guard offsets[entry] >= 1, offsets[entry] <= offsets[entry + 1], base + offsets[entry + 1] <= bytes.count else {
                    return nil
                }
                entries.append(Array(bytes[base + offsets[entry] ..< base + offsets[entry + 1]]))
            }
            at = base + offsets[count]
            return entries
        }

        /// The header, the name index, then the first dictionary of the top index.
        mutating func topDictionary() -> [Int: [Double]]? {
            at = Int(bytes[2])
            guard index() != nil, let tops = index(), let first = tops.first else {
                return nil
            }
            return Self.dictionary(first)
        }

        mutating func fontSelection(at offset: Int, count: Int) -> [Int]? {
            at = offset
            switch number(1) {
            case 0:
                return (0 ..< count).compactMap { _ in number(1) }
            case 3:
                guard let ranges = number(2), var first = number(2) else {
                    return nil
                }
                var fonts: [Int] = []
                for _ in 0 ..< ranges {
                    guard let font = number(1), let next = number(2), next >= first else {
                        return nil
                    }
                    fonts += Array(repeating: font, count: next - first)
                    first = next
                }
                return fonts.count == count ? fonts : nil
            default:
                return nil
            }
        }

        /// The CID of each glyph. Glyph 0 is CID 0 and is not written.
        mutating func charset(at offset: Int, count: Int) -> [Int]? {
            at = offset
            guard let format = number(1), format <= 2 else {
                return nil
            }
            var cids = [0]
            while cids.count < count {
                guard let first = number(2) else {
                    return nil
                }
                let left = format == 0 ? 0 : number(format) ?? -1
                guard left >= 0 else {
                    return nil
                }
                cids += first ... first + left
            }
            return cids.count == count ? cids : nil
        }

        /// The operators of a dictionary and their operands. A two byte operator `12 n` is 1200 + n.
        static func dictionary(_ bytes: [UInt8]) -> [Int: [Double]] {
            var result: [Int: [Double]] = [:]
            var operands: [Double] = []
            var index = 0
            while index < bytes.count {
                let byte = Int(bytes[index])
                if byte == 30 {
                    var text = ""
                    index += 1
                    real: while index < bytes.count {
                        for nibble in [bytes[index] >> 4, bytes[index] & 0xF] {
                            if nibble == 0xF {
                                break real
                            }
                            let marks = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "E", "E-", "", "-", ""]
                            text += marks[Int(nibble)]
                        }
                        index += 1
                    }
                    operands.append(Double(text) ?? 0)
                    index += 1
                } else if byte == 29, index + 4 < bytes.count {
                    let value = bytes[index + 1 ... index + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
                    operands.append(Double(Int32(bitPattern: value)))
                    index += 5
                } else if byte == 28 || byte >= 32 {
                    let (value, length) = integer(bytes, at: index)
                    operands.append(value)
                    index += length
                } else {
                    var operatorNumber = byte
                    if byte == 12, index + 1 < bytes.count {
                        index += 1
                        operatorNumber = 1200 + Int(bytes[index])
                    }
                    result[operatorNumber] = operands
                    operands = []
                    index += 1
                }
            }
            return result
        }

        /// The width a charstring states, as its difference from the nominal width, or nil when it states none.
        static func width(of bytes: [UInt8]) -> Double? {
            var operands: [Double] = []
            var index = 0
            while index < bytes.count {
                let byte = Int(bytes[index])
                if byte == 28 || byte >= 32 {
                    let (value, length) = integer(bytes, at: index)
                    operands.append(value)
                    index += length
                    continue
                }
                let states = switch byte {
                case 1, 3, 18, 19, 20, 23: operands.count % 2 == 1
                case 21: operands.count > 2
                case 4, 22: operands.count > 1
                case 14: operands.count == 1 || operands.count == 5
                default: false
                }
                return states ? operands.first : nil
            }
            return nil
        }

        /// One number operand and how many bytes it takes.
        private static func integer(_ bytes: [UInt8], at index: Int) -> (Double, Int) {
            let byte = Int(bytes[index])
            func next(_ offset: Int) -> Int {
                index + offset < bytes.count ? Int(bytes[index + offset]) : 0
            }
            switch byte {
            case 28:
                return (Double(Int16(bitPattern: UInt16(next(1) << 8 | next(2)))), 3)
            case 32 ... 246:
                return (Double(byte - 139), 1)
            case 247 ... 250:
                return (Double((byte - 247) * 256 + next(1) + 108), 2)
            case 251 ... 254:
                return (Double(-(byte - 251) * 256 - next(1) - 108), 2)
            default:
                let value = UInt32(next(1) << 24 | next(2) << 16 | next(3) << 8 | next(4))
                return (Double(Int32(bitPattern: value)) / 65536, 5)
            }
        }
    }
}
