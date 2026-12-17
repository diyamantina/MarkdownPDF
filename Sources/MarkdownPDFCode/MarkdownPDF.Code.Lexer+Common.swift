import MarkdownPDFNamespace

/// Languages of words, numbers, quotes and comments: Swift, C, Python and their like.
extension MarkdownPDF.Code.Lexer {
    mutating func lexCommon(to end: Int) {
        while cursor < end {
            lexCommonPiece()
        }
    }

    mutating func lexCommonPiece() {
        if bytes[cursor].isBlank {
            emit(.text, to: blankEnd(from: cursor))
        } else if !lexComment(), !lexQuote(), !lexMarkedWord(), !lexNumber(), !lexWord() {
            lexSign()
        }
    }

    mutating func lexSign() {
        let byte = bytes[cursor]
        emit(byte.isOne(of: "{}[](),;") ? .punctuation : byte.isOne(of: "=+-*/%<>!&|^~?:.") ? .operatorToken : .text, to: cursor + 1)
    }

    mutating func lexComment() -> Bool {
        for comment in language.blockComments where starts(with: comment.open, at: cursor) {
            emit(.comment, to: blockCommentEnd(comment))
            return true
        }
        for mark in language.lineComments where starts(with: mark, at: cursor) {
            emit(.comment, to: lineEnd(from: cursor))
            return true
        }
        return false
    }

    /// A comment without an end goes on to the end of the source, as it does for the compiler.
    private mutating func blockCommentEnd(_ comment: MarkdownPDF.Code.Language.Comment) -> Int {
        guard comment.nests else {
            return end(of: comment.close, from: cursor + comment.open.utf8.count) ?? bytes.count
        }
        var (index, depth) = (cursor, 0)
        while index < bytes.count {
            if starts(with: comment.open, at: index) {
                depth += 1
                index += comment.open.utf8.count
            } else if starts(with: comment.close, at: index) {
                depth -= 1
                index += comment.close.utf8.count
                if depth == 0 {
                    return index
                }
            } else {
                index += 1
            }
        }
        return index
    }

    // MARK: Quotes

    mutating func lexQuote() -> Bool {
        let byte = bytes[cursor]
        if byte == .hash, language.hasRawStrings {
            return lexRawString(from: cursor)
        }
        if language.stringPrefixes.contains(byte), language.quotes.contains(where: { $0.mark == self[cursor + 1] }) {
            guard let end = quoteEnd(from: cursor + 1) else {
                return false
            }
            emit(.string, to: end)
            return true
        }
        guard let end = quoteEnd(from: cursor) else {
            return false
        }
        emitQuoted(to: end)
        return true
    }

    /// The pieces of a quoted text: its letters, and the code in it, `\(name)`, `${name}` or `$name`.
    mutating func emitQuoted(to end: Int) {
        guard let insertion = language.insertion, language.quotes.contains(where: { $0.mark == bytes[cursor] && $0.inserts }) else {
            emit(.string, to: end)
            return
        }
        var index = cursor + 1
        while index < end {
            if bytes[index] == insertion.first, self[index + 1] == insertion.open {
                let close = closing([insertion.close], from: index + 2, to: end, spansLines: true, escapes: true)
                guard close.isFound else {
                    break
                }
                emit(.string, to: index)
                emit(.identifier, to: close.index)
                index = close.index
            } else if insertion.takesNames, bytes[index] == insertion.first, let stop = variableEnd(from: index), stop <= end {
                emit(.string, to: index)
                emit(language.form == .common ? .identifier : .property, to: stop)
                index = stop
            } else {
                index += bytes[index] == .backslash ? 2 : 1
            }
        }
        emit(.string, to: end)
    }

    /// The end of the text that the quote at `start` begins, or nil when no quote stands there or it has no partner.
    mutating func quoteEnd(from start: Int) -> Int? {
        let mark = self[start]
        guard let quote = language.quotes.first(where: { $0.mark == mark }) else {
            return nil
        }
        if quote.triples, self[start + 1] == mark, self[start + 2] == mark {
            let triple = String(repeating: Character(UnicodeScalar(mark)), count: 3)
            if let end = end(of: triple, from: start + 3) {
                return end
            }
            return lineEnd(from: start)
        }
        if quote.isCharacter {
            return characterEnd(from: start)
        }
        guard start >= unpaired[mark, default: 0] else {
            return nil
        }
        return nestedQuoteEnd(from: start, quote: quote)
    }

    /// The end of a quoted text whose insertions, `\(...)` or `${...}`, may hold quoted texts of their own.
    private mutating func nestedQuoteEnd(from start: Int, quote: MarkdownPDF.Code.Language.Quote) -> Int? {
        let close = closing([quote.mark], from: start + 1, to: bytes.count, spansLines: quote.spansLines, escapes: quote.escapes)
        guard !close.isFound else {
            return close.index
        }
        unpaired[quote.mark] = close.index
        return nil
    }

    /// Where everything in `open` is closed: a quote by its mark, an insertion by the sign that ends it. Or where the search gave up.
    private func closing(_ open: [UInt8], from start: Int, to end: Int, spansLines: Bool, escapes: Bool) -> (index: Int, isFound: Bool) {
        var open = open
        var index = start
        while index < end {
            let byte = bytes[index]
            if byte == .newline, !spansLines {
                break
            }
            let inner = language.quotes.first { $0.mark == open[open.count - 1] }
            let isInQuote = inner != nil
            if inner?.inserts == true, let insertion = language.insertion, byte == insertion.first, self[index + 1] == insertion.open {
                open.append(insertion.close)
                index += 2
            } else if byte == .backslash, isInQuote, escapes {
                index += 2
            } else if byte == open[open.count - 1] {
                open.removeLast()
                index += 1
                if open.isEmpty {
                    return (index, true)
                }
            } else {
                if !isInQuote, let insertion = language.insertion {
                    if byte == insertion.open {
                        open.append(insertion.close)
                    } else if language.quotes.contains(where: { $0.mark == byte && !$0.isCharacter }) {
                        open.append(byte)
                    }
                }
                index += 1
            }
        }
        return (index, false)
    }

    /// One character, or an escape, between two apostrophes. An apostrophe that is none of it, in a lifetime or a word, begins nothing.
    private func characterEnd(from start: Int) -> Int? {
        let mark = bytes[start]
        var index = start + 1
        let last = min(bytes.count, start + 14)
        while index < last, bytes[index] != .newline {
            if bytes[index] == .backslash {
                index += 2
            } else if bytes[index] == mark {
                return index > start + 1 && (index <= start + 5 || self[start + 1] == .backslash) ? index + 1 : nil
            } else {
                index += 1
            }
        }
        return nil
    }

    /// `#"..."#` of Swift, with any number of signs.
    private mutating func lexRawString(from start: Int) -> Bool {
        let quote = end(from: start) { $0 == .hash }
        guard self[quote] == UInt8(ascii: "\"") else {
            return false
        }
        let signs = String(repeating: "#", count: quote - start)
        let isTriple = self[quote + 1] == UInt8(ascii: "\"") && self[quote + 2] == UInt8(ascii: "\"")
        if isTriple {
            emit(.string, to: end(of: "\"\"\"" + signs, from: quote + 3) ?? lineEnd(from: start))
            return true
        }
        var index = quote + 1
        while index < bytes.count, bytes[index] != .newline {
            if bytes[index] == UInt8(ascii: "\""), starts(with: signs, at: index + 1) {
                index += 1 + signs.utf8.count
                break
            }
            index += 1
        }
        emit(.string, to: index)
        return true
    }

    // MARK: Numbers and words

    mutating func lexNumber() -> Bool {
        guard let end = numberEnd(from: cursor) else {
            return false
        }
        emit(.number, to: end)
        return true
    }

    func numberEnd(from start: Int) -> Int? {
        guard self[start].isDigit || self[start] == .dot && self[start + 1].isDigit && !self[start - 1].isWord else {
            return nil
        }
        let isHex = self[start] == UInt8(ascii: "0") && self[start + 1] | 0x20 == UInt8(ascii: "x")
        var index = start
        while index < bytes.count {
            let byte = bytes[index]
            if byte.isWord || byte == .dot && self[index + 1].isDigit {
                index += 1
            } else if byte.isOne(of: "+-"), !isHex, self[index - 1] | 0x20 == UInt8(ascii: "e"), self[index + 1].isDigit, self[index - 2].isDigit || self[index - 2] == .dot {
                index += 1
            } else if byte == UInt8(ascii: "'"), language.quotes.contains(where: \.isCharacter), self[index - 1].isHexDigit, self[index + 1].isHexDigit, index > start {
                index += 1
            } else {
                break
            }
        }
        return index
    }

    /// A word behind a sign: `@objc`, `#if`, `$x`, `\section`.
    private mutating func lexMarkedWord() -> Bool {
        let byte = bytes[cursor]
        guard let kind = language.markedWords[byte], self[cursor + 1].isWordStart else {
            return false
        }
        if language.directivesBeginLines, byte != UInt8(ascii: "@"), !isFirstInLine(cursor) {
            return false
        }
        var end = wordEnd(from: cursor + 1)
        while byte == UInt8(ascii: "@"), self[end] == .dot, self[end + 1].isWordStart {
            end = wordEnd(from: end + 1)
        }
        let word = text(cursor + 1 ..< end)
        emit(kind, to: end)
        if byte == .hash, word == "include" || word == "import" {
            emit(.text, to: spaceEnd(from: cursor))
            if self[cursor] == UInt8(ascii: "<") {
                let close = self.end(from: cursor) { $0 != UInt8(ascii: ">") && $0 != .newline }
                emit(.string, to: self[close] == UInt8(ascii: ">") ? close + 1 : close)
            }
        }
        return true
    }

    func isFirstInLine(_ index: Int) -> Bool {
        var index = index - 1
        while index >= 0, bytes[index] == .space || bytes[index] == .tab {
            index -= 1
        }
        return index < 0 || bytes[index] == .newline
    }

    mutating func lexWord() -> Bool {
        let byte = bytes[cursor]
        if byte == UInt8(ascii: "`"), language.hasQuotedNames {
            let end = wordEnd(from: cursor + 1)
            guard self[end] == byte, end > cursor + 1 else {
                return false
            }
            emit(.identifier, to: end + 1)
            return true
        }
        guard byte.isWordStart else {
            return false
        }
        let end = end(from: cursor) { $0.isWord || language.wordCharacters.contains($0) }
        emit(kind(ofWord: cursor ..< end), to: end)
        return true
    }

    private func kind(ofWord range: Range<Int>) -> MarkdownPDF.Code.Kind {
        // No word of any language here is longer, and a long name is not copied.
        guard range.count <= 24 else {
            return kind(ofName: range)
        }
        let word = language.ignoresCase ? text(range).lowercased() : text(range)
        let isMember = previous == .dot && self[range.lowerBound - 1] == .dot && self[range.lowerBound - 2] != .dot
        if !isMember || language.wordsAfterDot.contains(word) {
            if language.keywords.contains(word), !isLabel(word, range) {
                return .keyword
            }
            if language.contextualKeywords.contains(word), isModifier(at: range.upperBound) {
                return .keyword
            }
            if language.accessors.contains(word), isAccessor(at: range.upperBound) {
                return .keyword
            }
            if language.literals.contains(word) {
                return .literal
            }
            if language.types.contains(word) {
                return .type
            }
        }
        return kind(ofName: range)
    }

    private func kind(ofName range: Range<Int>) -> MarkdownPDF.Code.Kind {
        if language.capitalsAreTypes, bytes[range.lowerBound].isCapital {
            return .type
        }
        return isCall(range.upperBound) ? .function : .identifier
    }

    private func isCall(_ end: Int) -> Bool {
        self[end] == UInt8(ascii: "(")
    }

    /// Whether a word of the language is the label of an argument here: `move(in: x)`, `func f(for name: String)`.
    private func isLabel(_ word: String, _ range: Range<Int>) -> Bool {
        guard language.hasLabels, previous == UInt8(ascii: "(") || previous == UInt8(ascii: ",") else {
            return false
        }
        if self[range.upperBound] == UInt8(ascii: ":") {
            return true
        }
        guard ["as", "case", "default", "for", "if", "import", "in", "is", "operator", "repeat", "return", "where", "while"].contains(word) else {
            return false
        }
        // The second word of a label is a name, not a type: `case is A, is B:` has no labels.
        let name = spaceEnd(from: range.upperBound)
        return name > range.upperBound && self[name].isWordStart && !self[name].isCapital && self[wordEnd(from: name)] == UInt8(ascii: ":")
    }

    /// Whether a word that may also be a name stands before another word, as a modifier does: `some View`, `package func`.
    private func isModifier(at end: Int) -> Bool {
        let next = spaceEnd(from: end)
        return next > end && (self[next].isWordStart || self[next].isOne(of: "@([`"))
    }

    /// Whether `get` or `set` stands where an accessor does: before a block, the end of one, or another accessor. One that receives a value may name it
    /// first, as in `set(value) { }`.
    private func isAccessor(at end: Int) -> Bool {
        let next = blankEnd(from: end)
        if next == bytes.count || self[next].isOne(of: "{}") {
            return true
        }
        if next == end, self[next].isOne(of: "("), text(end - 3 ..< end).lowercased() == "set" {
            let name = blankEnd(from: next + 1)
            let close = blankEnd(from: wordEnd(from: name))
            let block = close < bytes.count && self[close].isOne(of: ")") ? blankEnd(from: close + 1) : bytes.count
            return block < bytes.count && self[block].isOne(of: "{")
        }
        guard next > end, self[next].isWordStart else {
            return false
        }
        return ["get", "set", "async", "throws", "mutating", "nonmutating"].contains(text(next ..< min(wordEnd(from: next), next + 12)))
    }
}
