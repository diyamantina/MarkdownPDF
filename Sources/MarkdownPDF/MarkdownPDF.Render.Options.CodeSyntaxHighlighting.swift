import Foundation
import MarkdownPDFCode
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls portable syntax coloring for fenced code blocks.
    ///
    /// The default value is ``enabled``: a block that names a language the library knows is coloured. Keywords are also
    /// heavier and comments slanted, so that they can be told apart without colour. A block without a language, or with one
    /// that is not known, is drawn in one colour; nothing is guessed. Colour changes no line and no page.
    /// Mermaid fences keep their separate diagram-rendering path.
    struct CodeSyntaxHighlighting: Equatable, Sendable {
        /// Whether fenced code is coloured.
        public var isEnabled: Bool

        /// Highlighting on or off.
        public init(isEnabled: Bool) {
            self.isEnabled = isEnabled
        }

        /// The languages that are coloured: the names a fence may have, the first of each being its own.
        public static var languages: [[String]] {
            MarkdownPDF.Code.languages
        }

        /// Code is drawn in one colour.
        public static let disabled = CodeSyntaxHighlighting(isEnabled: false)
        /// Code in a language the tokenizer knows is coloured.
        public static let enabled = CodeSyntaxHighlighting(isEnabled: true)
    }
}
