import MarkdownPDFNamespace

/// JSON, YAML, lines of settings, and differences.
extension MarkdownPDF.Code.Lexer {
    mutating func lexJSON() {
        while cursor < bytes.count {
            let byte = bytes[cursor]
            if byte.isBlank {
                emit(.text, to: blankEnd(from: cursor))
            } else if lexComment() {
                continue
            } else if let end = quoteEnd(from: cursor) {
                emit(self[blankEnd(from: end)] == UInt8(ascii: ":") ? .property : .string, to: end)
            } else if byte == UInt8(ascii: "-"), self[cursor + 1].isDigit, let end = numberEnd(from: cursor + 1) {
                emit(.number, to: end)
            } else if !lexNumber(), !lexWord() {
                emit(byte.isOne(of: "{}[],:") ? .punctuation : .text, to: cursor + 1)
            }
        }
    }

    // MARK: YAML

    mutating func lexYAML() {
        // The indent of the line that ended in `|` or `>`: what stands further in is its text.
        var textIndent: Int?
        while cursor < bytes.count {
            let end = lineEnd(from: cursor)
            let first = spaceEnd(from: cursor)
            if first == end {
                emit(.text, to: min(bytes.count, end + 1))
                continue
            }
            let indent = first - cursor
            if let outer = textIndent {
                if indent > outer {
                    emit(.text, to: first)
                    emit(.string, to: end)
                    emit(.text, to: min(bytes.count, end + 1))
                    continue
                }
                textIndent = nil
            }
            emit(.text, to: first)
            if lexYAMLLine(to: end) {
                textIndent = indent
            }
            emit(.text, to: min(bytes.count, max(cursor, end) + 1))
        }
    }

    /// Reads one line and says whether a text of several lines begins behind it.
    private mutating func lexYAMLLine(to end: Int) -> Bool {
        if self[cursor] == .hash {
            emit(.comment, to: end)
            return false
        }
        if starts(with: "---", at: cursor) || starts(with: "...", at: cursor) {
            emit(.punctuation, to: cursor + 3)
        }
        while self[cursor] == UInt8(ascii: "-"), self[cursor + 1].isBlank || cursor + 1 == end {
            emit(.operatorToken, to: cursor + 1)
            emit(.text, to: min(end, spaceEnd(from: cursor)))
        }
        if let colon = keyEnd(from: cursor, to: end) {
            emit(.property, to: colon)
            emit(.punctuation, to: colon + 1)
        }
        while cursor < end {
            let byte = bytes[cursor]
            if byte.isBlank {
                emit(.text, to: min(end, spaceEnd(from: cursor + 1)))
            } else if byte == .hash, self[cursor - 1].isBlank {
                emit(.comment, to: end)
            } else if byte.isOne(of: "\"'"), let close = quoteEnd(from: cursor) {
                emit(.string, to: close)
            } else if byte.isOne(of: "[]{},") {
                emit(.punctuation, to: cursor + 1)
            } else if byte.isOne(of: "&*!"), self[cursor + 1].isWord || self[cursor + 1] == byte {
                emit(.attribute, to: self.end(from: cursor) { !$0.isBlank && !$0.isOne(of: ",]}") })
            } else if byte.isOne(of: "|>"), previous == UInt8(ascii: ":") || previous == UInt8(ascii: "-") {
                emit(.operatorToken, to: self.end(from: cursor) { !$0.isBlank })
                return true
            } else {
                lexYAMLScalar(to: end)
            }
        }
        return false
    }

    /// Where a key ends, at its colon before a blank, or nil when the line has none.
    private mutating func keyEnd(from start: Int, to end: Int) -> Int? {
        guard !self[start].isOne(of: "{[") else {
            return nil
        }
        var index = start
        if self[index].isOne(of: "\"'") {
            guard let close = quoteEnd(from: index) else {
                return nil
            }
            index = close
        }
        while index < end {
            if bytes[index] == UInt8(ascii: ":"), index + 1 == end || self[index + 1].isBlank {
                return index
            }
            if bytes[index] == .hash, self[index - 1].isBlank {
                return nil
            }
            index += 1
        }
        return nil
    }

    /// A value without quotes: a number or a named value when it is nothing else, plain text otherwise.
    private mutating func lexYAMLScalar(to end: Int) {
        var stop = cursor
        while stop < end, !bytes[stop].isOne(of: ",]}"), !(bytes[stop] == .hash && self[stop - 1].isBlank) {
            if bytes[stop] == UInt8(ascii: ":"), self[stop + 1].isBlank, stop > cursor {
                emit(.property, to: stop)
                emit(.punctuation, to: stop + 1)
                return
            }
            stop += 1
        }
        stop = max(stop, cursor + 1)
        while stop > cursor + 1, self[stop - 1].isBlank {
            stop -= 1
        }
        let isShort = stop - cursor <= 24
        let digits = self[cursor] == UInt8(ascii: "-") ? cursor + 1 : cursor
        if isShort, language.literals.contains(text(cursor ..< stop)) {
            emit(.literal, to: stop)
        } else if let number = numberEnd(from: digits), number == stop {
            emit(.number, to: stop)
        } else {
            emit(.string, to: stop)
        }
    }

    // MARK: Settings

    mutating func lexSettings() {
        while cursor < bytes.count {
            let byte = bytes[cursor]
            if byte.isBlank {
                emit(.text, to: blankEnd(from: cursor))
                continue
            }
            let isFirst = isFirstInLine(cursor)
            if language.lineComments.contains(where: { starts(with: $0, at: cursor) }), isFirst || self[cursor - 1].isBlank {
                emit(.comment, to: lineEnd(from: cursor))
            } else if isFirst, byte == UInt8(ascii: "[") {
                let close = end(from: cursor) { $0 != UInt8(ascii: "]") && $0 != .newline }
                emit(.type, to: end(from: close) { $0 == UInt8(ascii: "]") })
            } else if isFirst, let equals = settingEnd(from: cursor) {
                emit(.property, to: equals)
            } else if !lexQuote(), !lexNumber(), !lexWord() {
                lexSign()
            }
        }
    }

    private func settingEnd(from start: Int) -> Int? {
        let equals = end(from: start) { $0 != UInt8(ascii: "=") && $0 != .newline }
        guard equals > start, self[equals] == UInt8(ascii: "=") else {
            return nil
        }
        var end = equals
        while end > start + 1, self[end - 1].isBlank {
            end -= 1
        }
        return end
    }

    // MARK: Differences

    mutating func lexDifference() {
        while cursor < bytes.count {
            let end = lineEnd(from: cursor)
            let kind: MarkdownPDF.Code.Kind = if ["+++ ", "--- ", "diff ", "index ", "new file", "deleted file", "rename ", "similarity "].contains(where: { starts(
                with: $0,
                at: cursor,
            ) }) {
                .attribute
            } else {
                switch self[cursor] {
                case UInt8(ascii: "@"): .type
                case UInt8(ascii: "+"), UInt8(ascii: ">"): .inserted
                case UInt8(ascii: "-"), UInt8(ascii: "<"): .deleted
                default: .text
                }
            }
            emit(kind, to: end)
            emit(.text, to: min(bytes.count, end + 1))
        }
    }
}
