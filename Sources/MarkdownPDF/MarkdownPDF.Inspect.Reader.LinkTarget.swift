import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// Where a link leads.
    enum LinkTarget: Hashable, Sendable {
        /// A web address or another URI.
        case uri(String)
        /// A named destination inside the document.
        case destination(String)
    }
}
