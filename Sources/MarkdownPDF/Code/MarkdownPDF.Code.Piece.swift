import MarkdownPDFNamespace

extension MarkdownPDF.Code {
    /// A stretch of the UTF-8 of a source, and what it is.
    struct Piece: Equatable {
        var range: Range<Int>
        var kind: Kind
    }
}
