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
        public var isEnabled: Bool

        public init(isEnabled: Bool) {
            self.isEnabled = isEnabled
        }

        public static let disabled = CodeSyntaxHighlighting(isEnabled: false)
        public static let enabled = CodeSyntaxHighlighting(isEnabled: true)
    }
}
