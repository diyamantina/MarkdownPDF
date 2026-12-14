import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Template {
    /// How the template writes a resume.
    struct Options: Equatable, Sendable {
        /// Whether section headings are written in capitals. The default is true.
        public var uppercaseSectionHeadings: Bool
        /// Whether a closing line says the document came from a template. The default is false.
        public var includeGeneratedNote: Bool

        /// How the text of a field is read. The default is ``FieldSyntax/plainText``.
        public var fieldSyntax: FieldSyntax

        /// Options, each with its default.
        public init(
            uppercaseSectionHeadings: Bool = true,
            includeGeneratedNote: Bool = false,
            fieldSyntax: FieldSyntax = .plainText,
        ) {
            self.uppercaseSectionHeadings = uppercaseSectionHeadings
            self.includeGeneratedNote = includeGeneratedNote
            self.fieldSyntax = fieldSyntax
        }
    }
}
