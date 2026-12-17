import MarkdownPDFNamespace

extension MarkdownPDF.Code {
    /// What a piece of source code is.
    enum Kind: CaseIterable {
        /// Blanks, and everything no rule names.
        case text
        case keyword
        case type
        /// A name that is called or declared with an argument list, and the name of a command.
        case function
        case identifier
        /// A key, a label of a value, an attribute of a tag, a variable of a shell.
        case property
        /// An annotation, a directive, an option of a command.
        case attribute
        case string
        case number
        /// A value the language names, such as `true`.
        case literal
        case comment
        case operatorToken
        case punctuation
        /// A line a difference adds.
        case inserted
        /// A line a difference takes away.
        case deleted
    }
}
