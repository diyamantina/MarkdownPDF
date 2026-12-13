import Foundation

public extension MarkdownPDF.Render.Options.Cover {
    /// Where the cover picture comes from. Both forms are values, so the renderer
    /// reads nothing it was not handed: the caller supplies the bytes, or names a
    /// file together with the folder it is relative to.
    enum ImageSource: Equatable, Sendable {
        /// The bytes of a PNG or JPEG file.
        case data(Data)
        /// A file path, read when the document is rendered. A relative path
        /// resolves against `baseURL`, or the current working directory when
        /// that is nil. An absolute path and a `file:` URL are used as given.
        case file(_ path: String, relativeTo: URL? = nil)
    }
}
