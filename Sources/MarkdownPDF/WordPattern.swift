/// A sentence with places in braces, such as `Page {page} of {total}`.
///
/// It is read once from left to right, so that a title with braces in it is written as it stands.
struct WordPattern {
    enum Piece: Equatable {
        case text(String)
        case place(String)
    }

    let pieces: [Piece]

    init(_ pattern: String) {
        var pieces: [Piece] = []
        var rest = pattern[...]
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            if open > rest.startIndex {
                pieces.append(.text(String(rest[..<open])))
            }
            pieces.append(.place(String(rest[rest.index(after: open) ..< close])))
            rest = rest[rest.index(after: close)...]
        }
        if !rest.isEmpty {
            pieces.append(.text(String(rest)))
        }
        self.pieces = pieces
    }

    /// The sentence with `values` in its places. A place without a value stays as it is written.
    func filled(_ values: [String: String]) -> String {
        pieces.map { piece in
            switch piece {
            case let .text(text): text
            case let .place(name): values[name] ?? "{\(name)}"
            }
        }.joined()
    }
}
