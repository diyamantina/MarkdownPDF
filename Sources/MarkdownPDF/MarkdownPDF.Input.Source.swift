import Foundation
@_exported import MarkdownPDFNamespace

public extension MarkdownPDF.Input {
    /// One Markdown document of a merged render, with the folder its relative images
    /// resolve against.
    ///
    /// Pass an array of sources to ``MarkdownPDF/Render/Engine/render(sources:startsEachSourceOnNewPage:)``
    /// to produce a single PDF. Because every source keeps its own base, the
    /// `![alt](../figures/a.png)` paths of different files need no rewriting.
    struct Source: Equatable, Sendable {
        /// The Markdown text.
        public var markdown: String

        /// The folder relative image paths in `markdown` resolve against. When nil, the
        /// current working directory is used, as for a single-document render.
        public var assetsBaseURL: URL?

        /// The pictures the caller has in memory: the bytes of a PNG or JPEG file by its address, exactly as `markdown` writes it. They come before
        /// the folder, and also stand for an address on the web, from where nothing is loaded.
        public var images: [String: Data]

        /// A label for the source, such as its file name. It is carried for callers and
        /// diagnostics and is not drawn into the PDF.
        public var name: String?

        /// A source from its text, its image folder, its label and the pictures given as bytes.
        public init(markdown: String, assetsBaseURL: URL? = nil, name: String? = nil, images: [String: Data] = [:]) {
            self.markdown = markdown
            self.assetsBaseURL = assetsBaseURL
            self.name = name
            self.images = images
        }
    }
}
