import Foundation
import MarkdownPDF
import MarkdownPDFNamespace

public extension MarkdownPDF.Mac {
    /// macOS renderer entry point reserved for platform-specific PDF generation.
    struct Renderer: Sendable {
        /// How every render is made.
        public var options: MarkdownPDF.Render.Options

        /// A renderer with `options`.
        public init(options: MarkdownPDF.Render.Options = MarkdownPDF.Render.Options()) {
            self.options = options
        }

        /// The PDF of one Markdown source. It is the portable renderer's output.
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
