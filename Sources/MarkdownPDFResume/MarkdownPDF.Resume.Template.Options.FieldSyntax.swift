import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Template.Options {
    /// How the text of a resume field reaches the Markdown.
    ///
    /// Either way a field stays the one line of text the template put it in: a
    /// line break in it becomes a space, and text that would start a heading, a
    /// list, a quote, a rule or a code fence is escaped. The email address is
    /// always written literally.
    enum FieldSyntax: Equatable, Sendable {
        /// Every character is text. Markdown punctuation is escaped, so
        /// `**bold**` prints with its asterisks.
        case plainText

        /// Inline Markdown is kept: links, bold, italics, code and
        /// strikethrough work inside a field. A title that already holds a link
        /// is not wrapped in the link of its `url` field, since links do not nest.
        case markdown
    }
}
