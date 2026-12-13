/// The text of a `/VisualOrder` sequence, gathered in drawing order and given back in reading order, for
/// ``MarkdownPDF/Inspect/Reader``.
struct PDFReadVisualOrder {
    /// What one character code, or one `/ActualText` span, stands for, and where it is drawn.
    struct Piece {
        var text: String
        var x: Double
        var y: Double
        var width: Double
        var fontSize: Double
    }

    private(set) var pieces: [Piece] = []

    /// Adds a piece and returns its index.
    mutating func add(_ piece: Piece) -> Int {
        pieces.append(piece)
        return pieces.count - 1
    }

    /// Stretches a piece to reach `end`, for a span whose text is drawn by several operators.
    mutating func extend(_ index: Int, to end: Double) {
        pieces[index].width = max(pieces[index].width, end - pieces[index].x)
    }

    /// The whole sequence as one piece in reading order, or nil when nothing was drawn.
    var whole: Piece? {
        Self.joined(pieces.reversed())
    }

    /// Adds the sequence to `words`, word by word in reading order.
    func add(to words: inout PDFReadWords) {
        for group in pieces.reversed().split(whereSeparator: { $0.text.allSatisfy(\.isWhitespace) }).enumerated() {
            if group.offset > 0 {
                words.close()
            }
            if let word = Self.joined(Array(group.element)) {
                words.add(word.text, x: word.x, y: word.y, width: word.width, fontSize: word.fontSize)
            }
        }
    }

    /// Pieces already in reading order as one. Its baseline is that of its widest piece: a point or mark is placed
    /// off the line of its letter.
    private static func joined(_ pieces: [Piece]) -> Piece? {
        guard let widest = pieces.max(by: { $0.width < $1.width }),
              let left = pieces.map(\.x).min(),
              let right = pieces.map({ $0.x + $0.width }).max()
        else {
            return nil
        }
        return Piece(
            text: pieces.map(\.text).joined(),
            x: left,
            y: widest.y,
            width: right - left,
            fontSize: pieces.map(\.fontSize).max() ?? widest.fontSize,
        )
    }
}
