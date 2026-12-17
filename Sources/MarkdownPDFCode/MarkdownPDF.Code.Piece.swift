import MarkdownPDFNamespace

public extension MarkdownPDF.Code {
    /// A stretch of the UTF-8 of a source, and what it is.
    struct Piece: Equatable, Sendable {
        /// Where the piece stands in the UTF-8 of the source. It never cuts a character.
        public internal(set) var range: Range<Int>
        /// What the piece is.
        public internal(set) var kind: Kind
    }
}
