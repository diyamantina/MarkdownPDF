import MarkdownPDFNamespace
import Foundation
import MarkdownPDF

extension MarkdownPDF.Mac {
    /// macOS renderer entry point reserved for platform-specific PDF generation.
    public struct Renderer: Sendable {
        public var options: MarkdownPDF.Render.Options

        public init(options: MarkdownPDF.Render.Options = MarkdownPDF.Render.Options()) {
            self.options = options
        }

        public func render(
            markdown: String,
            assetsBaseURL: URL? = nil,
        ) throws -> Data {
            try MarkdownPDF.Render.Engine(options: options).render(
                markdown: markdown,
                assetsBaseURL: assetsBaseURL,
            )
        }
    }
}
