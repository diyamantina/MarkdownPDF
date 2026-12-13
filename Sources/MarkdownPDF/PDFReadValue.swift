/// One PDF object as ``MarkdownPDF/Inspect/Reader`` reads it back from a file.
indirect enum PDFReadValue: Equatable {
    case null
    case boolean(Bool)
    case number(Double)
    case name(String)
    /// A literal or hexadecimal string, as its bytes.
    case string([UInt8])
    case array([PDFReadValue])
    case dictionary([String: PDFReadValue])
    /// A reference to an indirect object, by object number.
    case reference(Int)
    /// A stream: its dictionary and its bytes as stored, before any filter.
    case stream([String: PDFReadValue], [UInt8])

    var dictionary: [String: PDFReadValue]? {
        switch self {
        case let .dictionary(members), let .stream(members, _):
            members
        default:
            nil
        }
    }

    var array: [PDFReadValue]? {
        if case let .array(items) = self {
            return items
        }
        return nil
    }

    var number: Double? {
        if case let .number(value) = self {
            return value
        }
        return nil
    }

    /// The number as a whole number, cut toward zero, or nil when this is not a number. A file can hold a number that no
    /// `Int` holds (`Int` is 32 bits on wasm32): that is a fault of the file, reported as one and never converted.
    func integer(_ what: String) throws -> Int? {
        guard let number else {
            return nil
        }
        guard let integer = Int(exactly: number.rounded(.towardZero)) else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("\(what) is out of range")
        }
        return integer
    }

    var name: String? {
        if case let .name(value) = self {
            return value
        }
        return nil
    }

    var bytes: [UInt8]? {
        if case let .string(value) = self {
            return value
        }
        return nil
    }
}
