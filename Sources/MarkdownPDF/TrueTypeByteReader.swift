import Foundation

struct TrueTypeByteReader {
    var table: String
    var bytes: [UInt8]

    var count: Int {
        bytes.count
    }

    func requireRange(offset: Int, count: Int) throws {
        guard offset >= 0, count >= 0, offset <= bytes.count, count <= bytes.count - offset else {
            throw TrueTypeFontError.truncated(
                table: table,
                offset: offset,
                needed: count,
                tableLength: bytes.count,
            )
        }
    }

    /// A 32 bit length, offset or count of the font as a machine integer. `Int` is 32 bits on wasm32, where half of the
    /// values a font can hold do not fit: such a font is damaged, and converting the value would end the process.
    static func narrowed<Narrow: FixedWidthInteger>(_ value: UInt32, to _: Narrow.Type, table: String) throws -> Narrow {
        guard let narrow = Narrow(exactly: value) else {
            throw TrueTypeFontError.malformedTable(tag: table, reason: "the value \(value) is out of range")
        }
        return narrow
    }

    /// The 32 bit value at `offset` as a length, offset or count.
    func size32(at offset: Int) throws -> Int {
        try Self.narrowed(uint32(at: offset), to: Int.self, table: table)
    }

    func tag(at offset: Int) throws -> String {
        try requireRange(offset: offset, count: 4)
        let tagBytes = Array(bytes[offset ..< offset + 4])
        if let tag = String(bytes: tagBytes, encoding: .ascii) {
            return tag
        }
        return tagBytes.map { String(format: "%02X", locale: Locale(identifier: "en_US_POSIX"), $0) }.joined()
    }

    func uint8(at offset: Int) throws -> UInt8 {
        try requireRange(offset: offset, count: 1)
        return bytes[offset]
    }

    /// The bytes in `range`, bounds-checked. Used to copy out a CFF object (a charstring
    /// or subroutine) verbatim for a font rewrite.
    func bytes(in range: Range<Int>) throws -> [UInt8] {
        try requireRange(offset: range.lowerBound, count: range.count)
        return Array(bytes[range])
    }

    func uint16(at offset: Int) throws -> UInt16 {
        try requireRange(offset: offset, count: 2)
        return UInt16(bytes[offset]) << 8 | UInt16(bytes[offset + 1])
    }

    func int16(at offset: Int) throws -> Int16 {
        try Int16(bitPattern: uint16(at: offset))
    }

    func uint32(at offset: Int) throws -> UInt32 {
        try requireRange(offset: offset, count: 4)
        return UInt32(bytes[offset]) << 24
            | UInt32(bytes[offset + 1]) << 16
            | UInt32(bytes[offset + 2]) << 8
            | UInt32(bytes[offset + 3])
    }

    func fixed16Dot16(at offset: Int) throws -> Double {
        let rawValue = try Int32(bitPattern: uint32(at: offset))
        return Double(rawValue) / 65536
    }
}
