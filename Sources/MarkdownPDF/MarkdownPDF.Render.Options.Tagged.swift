import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls opt-in tagged PDF structure output.
    ///
    /// The default value is ``disabled``. When enabled, MarkdownPDF writes the
    /// PDF logical structure spine directly in Swift: `/MarkInfo`, `/Lang`,
    /// `/StructTreeRoot`, page `/StructParents`, marked-content IDs, and a
    /// `/ParentTree`. This first portable profile does not claim PDF/UA or
    /// PDF/A conformance.
    struct Tagged: Equatable, Sendable {
        /// Whether the structure is written.
        public var isEnabled: Bool
        /// The language of the document, as a tag such as `en-US`.
        public var language: String

        /// Tagging on or off. An empty language becomes `en-US`.
        public init(isEnabled: Bool, language: String = "en-US") {
            self.isEnabled = isEnabled
            self.language = language.isEmpty ? "en-US" : language
        }

        /// No structure.
        public static let disabled = MarkdownPDF.Render.Options.Tagged(isEnabled: false)
        /// Structure in `en-US`.
        public static let enabled = MarkdownPDF.Render.Options.Tagged(isEnabled: true)
    }
}
