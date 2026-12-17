@_exported import MarkdownPDFNamespace

public extension MarkdownPDF {
    /// Source code as pieces of text, each of one kind: what a page colours. Nothing here knows of PDF, so a web page can colour the same words.
    enum Code {
        /// The pieces of a source, in their order and without a gap: together they are the source, byte for byte, also when the code is broken.
        ///
        /// The language is the word after a fence, as in "swift" or "swift title=A". The result is nil when it names no language that is known;
        /// nothing is guessed from the code. The time grows with the length of the source.
        public static func pieces(of source: String, language: String?) -> [Piece]? {
            Language(hint: language).map { Lexer.pieces(of: source, in: $0) }
        }

        /// Whether a language of this name is known.
        public static func knows(_ language: String?) -> Bool {
            Language(hint: language) != nil
        }

        /// The languages: the names each is known by, the first being its own.
        public static let languages = Language.names
    }
}
