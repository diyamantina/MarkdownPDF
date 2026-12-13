import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Inspect.Reader {
    /// A font the pages use.
    public struct Font: Hashable, Sendable {
        /// The base font name, such as `Helvetica` or `ABCDEF+DejaVuSans`.
        public var name: String
        /// Whether the font program is in the file. A standard font is not embedded.
        public var isEmbedded: Bool
    }
}
