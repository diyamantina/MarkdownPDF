/// Gathers the characters a content stream shows into words with their boxes, for
/// ``MarkdownPDF/Inspect/Reader``.
///
/// A character that is white space ends the word before it. A character continues
/// the open word when it sits on the same baseline and starts where the word ends:
/// no more than a tenth of the font size after it, and no more than half a point
/// before it. A right-to-left letter also continues it from the other side, ending
/// where the word starts: those are drawn one by one, leftward, in the order they
/// are read. Anything else starts a new word, so two pieces of text drawn over
/// each other stay two words whose boxes overlap.
struct PDFReadWords {
    private(set) var words: [MarkdownPDF.Inspect.Reader.Word] = []
    /// Whether the last word can still grow.
    private var isOpen = false

    /// Ends the open word.
    mutating func close() {
        isOpen = false
    }

    /// Adds one shown character, or the text of a whole `/ActualText` span, and
    /// returns the index of the word it became part of, or nil for white space.
    @discardableResult
    mutating func add(_ text: String, x: Double, y: Double, width: Double, fontSize: Double) -> Int? {
        var visible = String(text.drop(while: \.isWhitespace))
        while visible.last?.isWhitespace == true {
            visible.removeLast()
        }
        guard !visible.isEmpty else {
            close()
            return nil
        }
        let startsWithSpace = text.first?.isWhitespace == true
        if isOpen, !startsWithSpace, let last = words.indices.last, abs(words[last].y - y) <= 0.01 {
            let gap = x - (words[last].x + words[last].width)
            if gap <= fontSize * 0.1, gap >= -0.5 {
                words[last].text += visible
                words[last].width = max(words[last].width, x + width - words[last].x)
                words[last].fontSize = max(words[last].fontSize, fontSize)
                isOpen = text.last?.isWhitespace != true
                return last
            }
            let before = words[last].x - (x + width)
            if before <= fontSize * 0.1, before >= -0.5,
               Self.isRightToLeft(visible.first), Self.isRightToLeft(words[last].text.last)
            {
                words[last].text += visible
                words[last].width = words[last].x + words[last].width - x
                words[last].x = x
                words[last].fontSize = max(words[last].fontSize, fontSize)
                isOpen = text.last?.isWhitespace != true
                return last
            }
        }
        words.append(MarkdownPDF.Inspect.Reader.Word(x: x, y: y, width: width, fontSize: fontSize, text: visible))
        isOpen = text.last?.isWhitespace != true
        return words.count - 1
    }

    /// Whether a character is a letter or point of a right-to-left script: Hebrew and Arabic with their
    /// presentation forms. Their digits run left to right and are not.
    static func isRightToLeft(_ character: Character?) -> Bool {
        guard let scalar = character?.unicodeScalars.first, scalar.properties.numericType == nil else {
            return false
        }
        switch scalar.value {
        case 0x0590 ... 0x08FF, 0xFB1D ... 0xFDFF, 0xFE70 ... 0xFEFF:
            return true
        default:
            return false
        }
    }

    /// Stretches a word to reach `end`, for a span whose text is drawn by several operators.
    mutating func extend(_ index: Int, to end: Double) {
        words[index].width = max(words[index].width, end - words[index].x)
    }
}
