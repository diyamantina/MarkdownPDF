import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Render.Options {
    /// Controls opt-in tagged PDF structure output.
    ///
    /// The default value is ``disabled``. When enabled, MarkdownPDF writes the
    /// PDF logical structure spine directly in Swift: `/MarkInfo`, `/Lang`,
    /// `/StructTreeRoot`, page `/StructParents`, marked-content IDs, and a
    /// `/ParentTree`. This first portable profile does not claim PDF/UA or
    /// PDF/A conformance.
    public struct Tagged: Equatable, Sendable {
        public var isEnabled: Bool
        public var language: String

        public init(isEnabled: Bool, language: String = "en-US") {
            self.isEnabled = isEnabled
            self.language = language.isEmpty ? "en-US" : language
        }

        public static let disabled = MarkdownPDF.Render.Options.Tagged(isEnabled: false)
        public static let enabled = MarkdownPDF.Render.Options.Tagged(isEnabled: true)
    }
}
