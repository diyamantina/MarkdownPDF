import Foundation

extension String? {
    var cleanValue: String? {
        switch self {
        case let .some(value):
            value.cleanValue
        case .none:
            nil
        }
    }
}

extension String {
    var cleanValue: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    func onOneLine() -> String {
        replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
    }

    /// Escapes what ``escapingInitialBlockMarker()`` leaves to the escaping of
    /// plain text: a quote, a bullet written with an asterisk, a rule and a code
    /// fence. Emphasis that opens the field (`*word*`, `_word_`, `**word**`) is kept.
    func escapingInitialMarkdownBlockMarker() -> String {
        guard let first else {
            return self
        }
        let isRule = count >= 3 && allSatisfy { $0 == first || $0 == " " } && filter { $0 == first }.count >= 3
        let startsBlock = switch first {
        case ">":
            true
        case "*":
            dropFirst().first.map { $0 == " " } ?? true || isRule
        case "_":
            isRule
        case "`", "~":
            hasPrefix("```") || hasPrefix("~~~")
        default:
            false
        }
        return startsBlock ? "\\\(self)" : self
    }

    func escapingInitialBlockMarker() -> String {
        if hasPrefix("#") ||
            hasPrefix("+") ||
            hasPrefix("-") ||
            hasPrefix("=")
        {
            return "\\\(self)"
        }

        var cursor = startIndex
        var foundDigit = false
        while cursor < endIndex, self[cursor].isNumber {
            foundDigit = true
            cursor = index(after: cursor)
        }

        guard foundDigit, cursor < endIndex else {
            return self
        }

        let marker = self[cursor]
        let afterMarker = index(after: cursor)
        guard marker == "." || marker == ")",
              afterMarker == endIndex || self[afterMarker] == " "
        else {
            return self
        }

        var output = self
        output.insert("\\", at: cursor)
        return output
    }
}
