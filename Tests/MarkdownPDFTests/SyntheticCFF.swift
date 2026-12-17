/// A name-keyed CFF program made of the glyphs and subroutines a test gives it, with no names for the glyphs.
struct SyntheticCFF {
    var charStrings: [[UInt8]]
    var globalSubrs: [[UInt8]] = []
    var localSubrs: [[UInt8]] = []
    /// Entries written before the others of the top dictionary.
    var topEntries: [UInt8] = []
    /// Entries of the private dictionary, around the place of the subroutines.
    var privateEntries: (before: [UInt8], after: [UInt8]) = ([], [])

    var bytes: [UInt8] {
        let start = [1, 0, 4, 4] + Self.index([Array("Face".utf8)])
        let afterTop = Self.index([]) + Self.index(globalSubrs)
        let glyphs = Self.index(charStrings)
        // Offsets are written in five bytes each, so that the length of the dictionary does not depend on them.
        let ownSize = privateEntries.before.count + 6 + privateEntries.after.count
        func top(glyphs: Int, own: Int) -> [UInt8] {
            Self.index([topEntries + Self.number(glyphs) + [17] + Self.number(ownSize) + Self.number(own) + [18]])
        }
        let glyphsAt = start.count + top(glyphs: 0, own: 0).count + afterTop.count
        let ownAt = glyphsAt + glyphs.count
        // The subroutines follow the private dictionary, so their place in it is its own size.
        let own = privateEntries.before + Self.number(ownSize) + [19] + privateEntries.after
        return start + top(glyphs: glyphsAt, own: ownAt) + afterTop + glyphs + own + Self.index(localSubrs)
    }

    private static func number(_ value: Int) -> [UInt8] {
        [29, UInt8(value >> 24 & 0xFF), UInt8(value >> 16 & 0xFF), UInt8(value >> 8 & 0xFF), UInt8(value & 0xFF)]
    }

    private static func index(_ objects: [[UInt8]]) -> [UInt8] {
        guard !objects.isEmpty else {
            return [0, 0]
        }
        var offsets = [1]
        for object in objects {
            offsets.append(offsets[offsets.count - 1] + object.count)
        }
        return [UInt8(objects.count >> 8), UInt8(objects.count & 0xFF), 4]
            + offsets.flatMap { number($0).dropFirst() }
            + objects.flatMap(\.self)
    }
}
