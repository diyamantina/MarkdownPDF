import Foundation

/// The indirect objects of a PDF file, found through its cross-reference table and
/// read on demand, for ``MarkdownPDF/Inspect/Reader``.
struct PDFReadObjects {
    let bytes: [UInt8]
    /// The byte offset of each object in use, by object number.
    let offsets: [Int: Int]
    /// The trailer dictionary of the newest cross-reference section.
    let trailer: [String: PDFReadValue]
    /// What this read has used of its limits.
    let budget: Budget

    init(bytes: [UInt8], limits: Limits? = nil) throws {
        self.bytes = bytes
        budget = Budget(limits ?? Limits(inputBytes: bytes.count))
        guard bytes.starts(with: Array("%PDF-".utf8)) else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the file does not start with %PDF-")
        }
        guard let marker = Self.lastIndex(of: Array("startxref".utf8), in: bytes) else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the file has no startxref")
        }
        var scanner = PDFReadScanner(bytes, at: marker + 9)
        guard let start = try scanner.value(allowReferences: false).integer("the startxref offset") else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("startxref is not followed by an offset")
        }

        var offsets: [Int: Int] = [:]
        var newestTrailer: [String: PDFReadValue]?
        var next: Int? = start
        var visited = Set<Int>()
        while let offset = next {
            guard offset >= 0, offset < bytes.count, visited.insert(offset).inserted else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a cross-reference offset points nowhere")
            }
            var section = PDFReadScanner(bytes, at: offset)
            section.skipWhitespace()
            guard section.consume("xref") else {
                throw MarkdownPDF.Inspect.Reader.ReadError.unsupported("a cross-reference stream")
            }
            while true {
                section.skipWhitespace()
                if section.consume("trailer") {
                    break
                }
                guard let first = try section.value(allowReferences: false).integer("a cross-reference object number"),
                      let count = try section.value(allowReferences: false).integer("a cross-reference entry count")
                else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a cross-reference subsection has no header")
                }
                guard first >= 0, count >= 0, first <= Int.max - count else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a cross-reference subsection header is out of range")
                }
                for index in 0 ..< count {
                    guard let position = try section.value(allowReferences: false).integer("a cross-reference offset"),
                          try section.value(allowReferences: false).number != nil
                    else {
                        throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a cross-reference entry is not two numbers")
                    }
                    section.skipWhitespace()
                    let inUse = section.consume("n")
                    if !inUse, !section.consume("f") {
                        throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a cross-reference entry is neither in use nor free")
                    }
                    // An older section never overrides a newer one.
                    let number = first + index
                    if inUse, offsets[number] == nil {
                        offsets[number] = position
                    }
                }
            }
            guard let trailer = try section.value().dictionary else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the trailer is not a dictionary")
            }
            if trailer["Encrypt"] != nil {
                throw MarkdownPDF.Inspect.Reader.ReadError.unsupported("an encrypted file")
            }
            newestTrailer = newestTrailer ?? trailer
            next = try trailer["Prev"]?.integer("the trailer /Prev")
        }
        guard let newestTrailer else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the file has no trailer")
        }
        self.offsets = offsets
        trailer = newestTrailer
    }

    private static func lastIndex(of needle: [UInt8], in bytes: [UInt8]) -> Int? {
        guard bytes.count >= needle.count else {
            return nil
        }
        var index = bytes.count - needle.count
        while index >= 0 {
            if bytes[index] == needle[0], Array(bytes[index ..< index + needle.count]) == needle {
                return index
            }
            index -= 1
        }
        return nil
    }

    /// The object `value` stands for: itself, or the object a reference names. A
    /// reference to an object the file does not hold is null, as the format says.
    func resolve(_ value: PDFReadValue?) throws -> PDFReadValue {
        try resolve(value, lengths: 0)
    }

    /// `lengths` counts the stream lengths being looked up: a `/Length` that is a reference is resolved by another
    /// call, and a file can make that chain endless.
    private func resolve(_ value: PDFReadValue?, lengths: Int) throws -> PDFReadValue {
        var current = value ?? .null
        var hops = 0
        while case let .reference(number) = current {
            guard let offset = offsets[number] else {
                return .null
            }
            hops += 1
            guard hops < 32, offset < bytes.count else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("object \(number) cannot be reached")
            }
            var scanner = PDFReadScanner(bytes, at: offset)
            current = try scanner.indirectObject { lengthObject in
                guard lengths < 32 else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the length of object \(number) cannot be reached")
                }
                return try resolve(.reference(lengthObject), lengths: lengths + 1).integer("a stream /Length")
            }
            try budget.parsed(scanner.position - offset)
        }
        return current
    }

    /// `value` resolved, when it is a dictionary or a stream.
    func dictionary(_ value: PDFReadValue?, what: String) throws -> [String: PDFReadValue] {
        guard let dictionary = try resolve(value).dictionary else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("\(what) is missing or is not a dictionary")
        }
        return dictionary
    }

    /// The bytes of a stream after its filter. Only no filter and `FlateDecode` are read.
    /// `isShort` is called when the last byte was missing and is put back.
    func streamData(_ value: PDFReadValue?, isShort: () -> Void = {}) throws -> [UInt8] {
        guard case let .stream(members, body) = try resolve(value) else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a stream is expected and something else is there")
        }
        let filter = try resolve(members["Filter"])
        let names: [String] = filter.array?.compactMap(\.name) ?? filter.name.map { [$0] } ?? []
        switch names {
        case []:
            try budget.decoded(body.count)
            return body
        case ["FlateDecode"]:
            if try resolve(members["DecodeParms"]) != .null {
                throw MarkdownPDF.Inspect.Reader.ReadError.unsupported("a FlateDecode stream with a predictor")
            }
            let inflated: [UInt8]
            do {
                inflated = try inflate(body, isShort: isShort)
            } catch PDFDeflate.InflateError.outputTooLarge {
                throw budget.streamTooLarge
            } catch {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a FlateDecode stream does not inflate")
            }
            try budget.decoded(inflated.count)
            return inflated
        default:
            throw MarkdownPDF.Inspect.Reader.ReadError.unsupported("the stream filter \(names.joined(separator: ", "))")
        }
    }

    /// Inflates `body`. Some programs that save a file again take a last byte of 10 or 13 for the end of line before
    /// `endstream` and write a `/Length` that is one too small. That byte is the last of the checksum, so the data is
    /// whole, and the checksum proves which of the two it was: nothing else is let through.
    private func inflate(_ body: [UInt8], isShort: () -> Void) throws -> [UInt8] {
        do {
            return try Array(PDFDeflate.inflateZlib(Data(body), maximumSize: budget.limits.streamBytes))
        } catch PDFDeflate.InflateError.unexpectedEndOfInput {
            for last: UInt8 in [0x0A, 0x0D] {
                do {
                    let inflated = try PDFDeflate.inflateZlib(Data(body + [last]), maximumSize: budget.limits.streamBytes)
                    isShort()
                    return Array(inflated)
                } catch PDFDeflate.InflateError.checksumMismatch {
                    continue
                }
            }
            throw PDFDeflate.InflateError.unexpectedEndOfInput
        }
    }
}
