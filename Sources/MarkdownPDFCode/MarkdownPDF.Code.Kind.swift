import MarkdownPDFNamespace

public extension MarkdownPDF.Code {
    /// What a piece of source code is.
    enum Kind: CaseIterable, Sendable {
        /// Blanks, and everything no rule names.
        case text
        /// A word the language keeps for itself, a tag, a heading of Markdown.
        case keyword
        /// The name of a type, a part of a selector, the heading of a group of settings.
        case type
        /// A name that is called or declared with an argument list, and the name of a command.
        case function
        /// Any other name.
        case identifier
        /// A key, a label of a value, an attribute of a tag, a variable of a shell.
        case property
        /// An annotation, a directive, an option of a command.
        case attribute
        /// A quoted text. Code inside it is a piece of its own.
        case string
        /// A number, with its unit in CSS.
        case number
        /// A value the language names, such as `true`.
        case literal
        /// A comment, and the prompt of a session in a terminal.
        case comment
        /// A sign that works on values.
        case operatorToken
        /// A sign that groups or separates.
        case punctuation
        /// A line a difference adds.
        case inserted
        /// A line a difference takes away.
        case deleted
    }
}
