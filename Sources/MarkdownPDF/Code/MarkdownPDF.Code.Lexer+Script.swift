import MarkdownPDFNamespace

/// JavaScript with elements of a page in it, as JSX and TSX have them.
extension MarkdownPDF.Code.Lexer {
    /// What the cursor stands in.
    private enum Place {
        /// Code, with the braces that are open in it.
        case code(braces: Int)
        /// Behind the name of a tag.
        case tag(closes: Bool)
        /// Between two tags.
        case words
    }

    mutating func lexScript() {
        var places = [Place.code(braces: 0)]
        while cursor < bytes.count {
            switch places[places.count - 1] {
            case let .code(braces): lexScriptCode(braces, &places)
            case let .tag(closes): lexScriptTag(closes, &places)
            case .words: lexScriptWords(&places)
            }
        }
    }

    private mutating func lexScriptCode(_ braces: Int, _ places: inout [Place]) {
        let byte = bytes[cursor]
        if byte == UInt8(ascii: "{") {
            places[places.count - 1] = .code(braces: braces + 1)
        } else if byte == UInt8(ascii: "}") {
            if braces > 0 {
                places[places.count - 1] = .code(braces: braces - 1)
            } else if places.count > 1 {
                places.removeLast()
            }
        } else if byte == UInt8(ascii: "<"), beginsTag() {
            places.append(.tag(closes: lexTagName()))
            return
        }
        lexCommonPiece()
    }

    /// Whether the sign at the cursor begins an element: where a value is expected. Behind a name or a bracket it compares, or begins a type.
    private func beginsTag() -> Bool {
        let next = self[cursor + 1]
        guard next.isWordStart || next.isOne(of: ">/") else {
            return false
        }
        let last = pieces.suffix(2).last { $0.kind != .text }
        guard last?.kind == .keyword || !(previous.isWord || previous.isOne(of: ")]\"'`")) else {
            return false
        }
        // `<T, U>(a: T)` and `<T extends A>(a: T)` are the types of a function.
        let name = markupNameEnd(from: cursor + 1)
        return self[name] != UInt8(ascii: ",") && !starts(with: "extends ", at: blankEnd(from: name))
    }

    /// Reads `<name` or `</name`, and says whether it is the second.
    private mutating func lexTagName() -> Bool {
        let closes = self[cursor + 1] == UInt8(ascii: "/")
        emit(.operatorToken, to: cursor + (closes ? 2 : 1))
        emit(.keyword, to: markupNameEnd(from: cursor))
        return closes
    }

    private mutating func lexScriptTag(_ closes: Bool, _ places: inout [Place]) {
        let byte = bytes[cursor]
        if byte == UInt8(ascii: ">") {
            emit(.operatorToken, to: cursor + 1)
            places.removeLast()
            if !closes {
                places.append(.words)
            } else if case .words = places[places.count - 1] {
                places.removeLast()
            }
        } else if byte == UInt8(ascii: "/"), self[cursor + 1] == UInt8(ascii: ">") {
            emit(.operatorToken, to: cursor + 2)
            places.removeLast()
        } else if byte == UInt8(ascii: "{") {
            emit(.punctuation, to: cursor + 1)
            places.append(.code(braces: 0))
        } else if byte.isBlank {
            emit(.text, to: blankEnd(from: cursor))
        } else if byte.isWordStart {
            emit(.property, to: markupNameEnd(from: cursor))
        } else if byte.isOne(of: "\"'"), let end = quoteEnd(from: cursor) {
            emit(.string, to: end)
        } else {
            emit(.operatorToken, to: cursor + 1)
        }
    }

    private mutating func lexScriptWords(_ places: inout [Place]) {
        let next = self[cursor + 1]
        if bytes[cursor] == UInt8(ascii: "{") {
            emit(.punctuation, to: cursor + 1)
            places.append(.code(braces: 0))
        } else if bytes[cursor] == UInt8(ascii: "<"), next.isWordStart || next.isOne(of: ">/") {
            places.append(.tag(closes: lexTagName()))
        } else {
            emit(.text, to: max(cursor + 1, end(from: cursor) { !$0.isOne(of: "<{") }))
        }
    }
}
