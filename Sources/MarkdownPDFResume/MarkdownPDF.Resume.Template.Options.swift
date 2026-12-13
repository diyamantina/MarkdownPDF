import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Resume.Template {
    public struct Options: Equatable, Sendable {
        public var uppercaseSectionHeadings: Bool
        public var includeGeneratedNote: Bool

        /// How the text of a field is read. The default is ``FieldSyntax/plainText``.
        public var fieldSyntax: FieldSyntax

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
