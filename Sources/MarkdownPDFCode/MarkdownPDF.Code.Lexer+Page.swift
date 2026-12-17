import MarkdownPDFNamespace

/// What pages are written in: CSS, HTML and XML, Markdown.
extension MarkdownPDF.Code.Lexer {
    mutating func lexCSS(to end: Int) {
        // Whether a value is being read, from the colon of a property to the end of it.
        var isValue = false
        var depth = 0
        while cursor < end {
            let byte = bytes[cursor]
            if byte.isBlank {
                emit(.text, to: min(end, blankEnd(from: cursor)))
            } else if lexComment() {
                continue
            } else if starts(with: "//", at: cursor), previous != UInt8(ascii: ":"), !isValue {
                emit(.comment, to: lineEnd(from: cursor))
            } else if byte.isOne(of: "\"'"), let close = quoteEnd(from: cursor) {
                emit(.string, to: close)
            } else if byte == UInt8(ascii: "@") {
                emit(.keyword, to: cssNameEnd(from: cursor + 1))
            } else if byte == UInt8(ascii: "$") {
                emit(.property, to: cssNameEnd(from: cursor + 1))
            } else if byte == .hash, isValue {
                emit(.number, to: cssNameEnd(from: cursor + 1))
            } else if byte.isDigit || byte == .dot && self[cursor + 1].isDigit || byte.isOne(of: "+-") && isValue && (self[cursor + 1].isDigit || self[cursor + 1] == .dot) {
                var stop = self.end(from: cursor + 1) { $0.isWord || $0 == .dot }
                if self[stop] == UInt8(ascii: "%") {
                    stop += 1
                }
                emit(.number, to: stop)
            } else if byte.isWordStart || byte == UInt8(ascii: "-") || byte.isOne(of: ".#") && (self[cursor + 1].isWordStart || self[cursor + 1] == UInt8(ascii: "-")) {
                isValue = lexCSSName(isValue: isValue, depth: depth)
            } else {
                depth += byte == UInt8(ascii: "{") ? 1 : byte == UInt8(ascii: "}") ? -1 : 0
                if byte.isOne(of: "{};") {
                    isValue = false
                }
                emit(byte.isOne(of: "{}[]();,") ? .punctuation : .operatorToken, to: cursor + 1)
            }
        }
    }

    private func cssNameEnd(from start: Int) -> Int {
        end(from: start) { $0.isWord || $0 == UInt8(ascii: "-") }
    }

    /// Reads a name: a property before its colon, a part of a selector, or a word of a value. Returns whether a value follows.
    private mutating func lexCSSName(isValue: Bool, depth: Int) -> Bool {
        let end = cssNameEnd(from: cursor + 1)
        if isValue {
            emit(starts(with: "--", at: cursor) ? .property : self[end] == UInt8(ascii: "(") ? .function : .literal, to: end)
            return true
        }
        let colon = blankEnd(from: end)
        let mayBegin = previous == 0 || previous.isOne(of: "{;}/")
        if mayBegin, depth > 0 || previous != UInt8(ascii: "}"), self[colon] == UInt8(ascii: ":"), self[colon + 1] != UInt8(ascii: ":"), depth > 0 || self[colon + 1].isBlank {
            emit(.property, to: end)
            emit(.text, to: colon)
            emit(.punctuation, to: colon + 1)
            return true
        }
        emit(.type, to: end)
        return false
    }

    // MARK: HTML and XML

    mutating func lexMarkup() {
        while cursor < bytes.count {
            if lexComment() {
                continue
            }
            let next = self[cursor + 1]
            if bytes[cursor] == UInt8(ascii: "<"), next.isWordStart || next == UInt8(ascii: "/") {
                lexTag()
            } else if starts(with: "<![CDATA[", at: cursor), let end = end(of: "]]>", from: cursor) {
                emit(.string, to: end)
            } else if bytes[cursor] == UInt8(ascii: "<"), next.isOne(of: "!?") {
                let end = end(from: cursor) { $0 != UInt8(ascii: ">") }
                emit(.attribute, to: min(bytes.count, end + 1))
            } else if bytes[cursor] == UInt8(ascii: "&") {
                let end = end(from: cursor + 1) { $0.isWord || $0 == .hash }
                emit(self[end] == UInt8(ascii: ";") ? .literal : .text, to: self[end] == UInt8(ascii: ";") ? end + 1 : max(end, cursor + 1))
            } else {
                emit(.text, to: max(cursor + 1, end(from: cursor) { $0 != UInt8(ascii: "<") && $0 != UInt8(ascii: "&") }))
            }
        }
    }

    private mutating func lexTag() {
        let isClosing = self[cursor + 1] == UInt8(ascii: "/")
        emit(.operatorToken, to: cursor + (isClosing ? 2 : 1))
        let nameEnd = markupNameEnd(from: cursor)
        let name = nameEnd - cursor <= 6 ? text(cursor ..< nameEnd).lowercased() : ""
        emit(.keyword, to: nameEnd)
        while cursor < bytes.count {
            let byte = bytes[cursor]
            if byte == UInt8(ascii: ">") {
                emit(.operatorToken, to: cursor + 1)
                break
            }
            // A tag that is not closed ends where the next one begins.
            if byte == UInt8(ascii: "<") {
                return
            }
            if byte.isBlank {
                emit(.text, to: blankEnd(from: cursor))
            } else if byte.isOne(of: "\"'"), let end = quoteEnd(from: cursor) {
                emit(.string, to: end)
            } else if byte.isWordStart {
                emit(.property, to: markupNameEnd(from: cursor))
            } else {
                emit(byte.isOne(of: "/=") ? .operatorToken : .text, to: cursor + 1)
            }
        }
        if !isClosing, name == "style" || name == "script" {
            lexInside(name)
        }
    }

    /// The style or the script in a page, in its own language.
    private mutating func lexInside(_ name: String) {
        guard let close = end(of: "</" + name, from: cursor), let inner = MarkdownPDF.Code.Language(hint: name == "style" ? "css" : "javascript") else {
            return
        }
        let start = cursor
        let end = close - name.utf8.count - 2
        for piece in Self.pieces(of: text(start ..< end), in: inner) {
            emit(piece.kind, to: start + piece.range.upperBound)
        }
    }

    func markupNameEnd(from start: Int) -> Int {
        end(from: start) { $0.isWord || $0.isOne(of: "-:.") }
    }

    // MARK: Markdown

    mutating func lexMarkdown() {
        var fence: (mark: UInt8, count: Int)?
        while cursor < bytes.count {
            let end = lineEnd(from: cursor)
            let first = spaceEnd(from: cursor)
            let mark = self[first]
            let count = self.end(from: first) { $0 == mark } - first
            if let open = fence {
                let closes = mark == open.mark && count >= open.count && spaceEnd(from: first + count) >= end
                emit(closes ? .attribute : .string, to: end)
                fence = closes ? nil : open
            } else if first < end, mark.isOne(of: "`~"), count >= 3 {
                emit(.attribute, to: end)
                fence = (mark, count)
            } else if mark == .hash, count <= 6, self[first + count].isBlank || first + count == end {
                emit(.keyword, to: end)
            } else {
                lexMarkdownLine(to: end)
            }
            emit(.text, to: min(bytes.count, max(end, cursor) + 1))
        }
    }

    private mutating func lexMarkdownLine(to end: Int) {
        let first = spaceEnd(from: cursor)
        emit(.text, to: min(first, end))
        while self[cursor] == UInt8(ascii: ">") {
            emit(.operatorToken, to: cursor + 1)
            emit(.text, to: min(end, spaceEnd(from: cursor)))
        }
        let digits = self.end(from: cursor, while: \.isDigit)
        if self[cursor].isOne(of: "-*+"), self[cursor + 1] == .space {
            emit(.operatorToken, to: cursor + 1)
        } else if digits > cursor, self[digits].isOne(of: ".)"), self[digits + 1] == .space {
            emit(.operatorToken, to: digits + 1)
        }
        while cursor < end {
            let byte = bytes[cursor]
            if byte == .backslash {
                emit(.text, to: min(end, cursor + 2))
            } else if byte == UInt8(ascii: "`"), let close = codeSpanEnd(from: cursor, to: end) {
                emit(.string, to: close)
            } else if starts(with: "](", at: cursor) {
                emit(.punctuation, to: cursor + 2)
                emit(.property, to: min(end, self.end(from: cursor) { $0 != UInt8(ascii: ")") && $0 != .newline }))
            } else if byte.isOne(of: "*_") {
                emit(.operatorToken, to: min(end, self.end(from: cursor) { $0 == byte }))
            } else if byte.isOne(of: "[]()|!") {
                emit(.punctuation, to: cursor + 1)
            } else if starts(with: "<!--", at: cursor), let close = self.end(of: "-->", from: cursor) {
                emit(.comment, to: close)
            } else {
                emit(.text, to: max(cursor + 1, min(end, self.end(from: cursor) { !$0.isOne(of: "\\`]*_[()|!<\n") })))
            }
        }
    }

    private mutating func codeSpanEnd(from start: Int, to end: Int) -> Int? {
        let mark = UInt8(ascii: "`")
        guard start >= unpaired[mark, default: 0] else {
            return nil
        }
        let count = self.end(from: start) { $0 == mark } - start
        // Longer marks are rare, and each length would be another walk over the line.
        guard count <= 3 else {
            return nil
        }
        var index = start + count
        while index < end {
            let run = self.end(from: index) { $0 == mark } - index
            if run == count {
                return index + run
            }
            index += max(run, 1)
        }
        unpaired[mark] = start + count
        return nil
    }
}
