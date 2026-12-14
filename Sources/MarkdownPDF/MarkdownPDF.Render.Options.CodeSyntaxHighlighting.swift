import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls portable syntax coloring for fenced code blocks.
    ///
    /// The default value is ``disabled``. When enabled, the renderer applies a
    /// narrow Pure Swift tokenizer to supported language hints and emits
    /// DeviceRGB text colors directly in the PDF content stream. Unsupported or
    /// missing language hints keep the existing plain monospaced rendering.
    /// Mermaid fences keep their separate diagram-rendering path.
    struct CodeSyntaxHighlighting: Equatable, Sendable {
        /// Whether fenced code is coloured.
        public var isEnabled: Bool

        /// Highlighting on or off.
        public init(isEnabled: Bool) {
            self.isEnabled = isEnabled
        }

        /// Code is drawn in one colour.
        public static let disabled = CodeSyntaxHighlighting(isEnabled: false)
        /// Code in a language the tokenizer knows is coloured.
        public static let enabled = CodeSyntaxHighlighting(isEnabled: true)
    }
}
