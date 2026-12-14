import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Which of the four faces of a document text is set in.
    enum FontRole: Equatable, Sendable {
        /// The face of ordinary text.
        case regular
        /// The bold face.
        case bold
        /// The italic face.
        case italic
        /// The face of code, with every character the same width.
        case monospaced
    }
}
