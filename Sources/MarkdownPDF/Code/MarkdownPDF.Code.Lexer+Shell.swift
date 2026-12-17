import MarkdownPDFNamespace

/// Commands of a shell, and sessions of them.
extension MarkdownPDF.Code.Lexer {
    mutating func lexShell(to end: Int) {
        // Whether a command may begin here. A word such as `if` is a keyword there and an argument elsewhere.
        var beginsCommand = true
        // The words since `for`, `case` or `select`: the second one may be `in`.
        var sinceLoop = 9
        // Whether the value of an assignment is being read. A command may follow it.
        var isAssigned = false
        while cursor < end {
            let byte = bytes[cursor]
            if byte == .newline {
                emit(.text, to: cursor + 1)
                beginsCommand = true
            } else if byte.isBlank {
                emit(.text, to: cursor + 1)
                beginsCommand = beginsCommand || isAssigned
                isAssigned = false
            } else if beginsCommand, byte.isWordStart, let equals = assignmentEnd(from: cursor) {
                emit(.property, to: equals)
                emit(.operatorToken, to: equals + 1)
                (beginsCommand, isAssigned) = (false, true)
            } else if byte == .hash, cursor == 0 || self[cursor - 1].isBlank || self[cursor - 1].isOne(of: ";(") {
                emit(.comment, to: min(end, lineEnd(from: cursor)))
            } else if byte == .backslash {
                emit(.text, to: min(end, cursor + 2))
            } else if byte == UInt8(ascii: "$") {
                lexVariable(to: end)
                beginsCommand = false
            } else if byte.isOne(of: "\"'"), let close = quoteEnd(from: cursor) {
                emitQuoted(to: min(end, close))
                beginsCommand = false
            } else if starts(with: "<<", at: cursor), self[cursor + 2] != UInt8(ascii: "<"), lexHereDocument(to: end) {
                beginsCommand = true
            } else if byte.isOne(of: "|&;(){}!`") {
                emit(byte.isOne(of: "(){};") ? .punctuation : .operatorToken, to: cursor + 1)
                beginsCommand = true
            } else if byte.isOne(of: "<>=[]") {
                emit(.operatorToken, to: cursor + 1)
            } else {
                let stop = min(end, self.end(from: cursor) { !$0.isBlank && !$0.isOne(of: "\"'$|&;(){}<>`=\\") })
                let next = max(stop, cursor + 1)
                (beginsCommand, sinceLoop) = lexShellWord(to: next, beginsCommand: beginsCommand, sinceLoop: sinceLoop)
            }
        }
    }

    /// Where the name of an assignment ends, at its sign.
    private func assignmentEnd(from start: Int) -> Int? {
        let end = wordEnd(from: start)
        return self[end] == UInt8(ascii: "=") ? end : nil
    }

    private mutating func lexShellWord(to end: Int, beginsCommand: Bool, sinceLoop: Int) -> (Bool, Int) {
        let word = end - cursor <= 24 ? text(cursor ..< end) : ""
        if beginsCommand, language.keywords.contains(word), word != "in" {
            emit(.keyword, to: end)
            let isLoop = word == "for" || word == "case" || word == "select" || word == "function"
            return (!isLoop && word != "fi" && word != "done" && word != "esac", isLoop ? 0 : 9)
        }
        if sinceLoop == 1, word == "in" {
            emit(.keyword, to: end)
            return (false, 9)
        }
        if beginsCommand {
            emit(language.contextualKeywords.contains(word) ? .keyword : .function, to: end)
            return (false, sinceLoop + 1)
        }
        let isOption = bytes[cursor] == UInt8(ascii: "-") && end - cursor > 1
        emit(isOption ? .attribute : bytes[cursor ..< end].allSatisfy(\.isDigit) ? .number : .identifier, to: end)
        return (false, sinceLoop + 1)
    }

    /// `$name`, `${name}`, `$1`, and the sign alone of `$(command)`.
    private mutating func lexVariable(to end: Int) {
        if let stop = variableEnd(from: cursor) {
            emit(.property, to: min(end, stop))
        } else {
            emit(.operatorToken, to: cursor + 1)
        }
    }

    /// Where a variable that begins with the sign at `start` ends, or nil when the sign is none.
    func variableEnd(from start: Int) -> Int? {
        let next = self[start + 1]
        if next.isWordStart {
            return wordEnd(from: start + 1)
        }
        guard language.form != .common else {
            return nil
        }
        if next == UInt8(ascii: "{") {
            let close = end(from: start) { $0 != UInt8(ascii: "}") && $0 != .newline }
            return self[close] == UInt8(ascii: "}") ? close + 1 : close
        }
        return next.isDigit || next.isOne(of: "@*#?$!-") ? start + 2 : nil
    }

    /// The text of `<<MARK` from the next line to the line that is the mark. Without such a line it is no here document.
    private mutating func lexHereDocument(to end: Int) -> Bool {
        let isIndented = self[cursor + 2] == UInt8(ascii: "-")
        let start = spaceEnd(from: cursor + (isIndented ? 3 : 2))
        let quote = self[start].isOne(of: "\"'") ? self[start] : nil
        let name = quote == nil ? start : start + 1
        let nameEnd = wordEnd(from: name)
        guard nameEnd > name, quote == nil || self[nameEnd] == quote, !missing.contains("<<") else {
            return false
        }
        let mark = text(name ..< nameEnd)
        var line = lineEnd(from: nameEnd) + 1
        let body = line
        while line < end {
            let lineStop = lineEnd(from: line)
            let first = isIndented ? self.end(from: line) { $0 == .tab } : line
            if lineStop - first == mark.utf8.count, starts(with: mark, at: first) {
                emit(.operatorToken, to: cursor + (isIndented ? 3 : 2))
                emit(.string, to: quote == nil ? nameEnd : nameEnd + 1)
                // What follows the mark on its line is still the command. Another document in it is read as a part of this one.
                let hadMissing = missing.contains("<<")
                missing.insert("<<")
                lexShell(to: min(body, end))
                if !hadMissing {
                    missing.remove("<<")
                }
                emit(.string, to: lineStop)
                return true
            }
            line = lineStop + 1
        }
        // One unfinished document is enough to know that the rest is read as commands; each more would be another walk to the end.
        missing.insert("<<")
        return false
    }

    /// A session. A line that begins with a prompt is a command, every other line is what a command printed and stays plain.
    mutating func lexConsole() {
        while cursor < bytes.count {
            let line = lineEnd(from: cursor)
            if let command = promptEnd(from: cursor, to: line) {
                emit(.comment, to: command)
                var end = line
                while end < bytes.count, self[end - 1] == .backslash {
                    end = lineEnd(from: end + 1)
                }
                lexShell(to: end)
            }
            emit(.text, to: min(bytes.count, max(lineEnd(from: cursor), line) + 1))
        }
    }

    /// Where the command begins behind "$ ", "% " or "name@host folder % ", or nil when the line has no prompt.
    private func promptEnd(from start: Int, to end: Int) -> Int? {
        let first = spaceEnd(from: start)
        if self[first].isOne(of: "$%"), self[first + 1] == .space {
            return first + 2
        }
        // A prompt with a name: no blank before the "@", and the sign within the line.
        let name = self.end(from: first) { $0.isWord || $0.isOne(of: ".-") }
        guard name > first, self[name] == UInt8(ascii: "@") else {
            return nil
        }
        let sign = self.end(from: name) { !$0.isOne(of: "$%#\n") }
        return sign < end && self[sign + 1] == .space ? sign + 2 : nil
    }
}
