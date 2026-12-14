import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// An entry of the outline (the bookmarks), in the order a reader lists them.
    struct OutlineItem: Equatable, Sendable {
        /// The text of the entry.
        public var title: String
        /// 1 for a top entry, 2 for an entry under it, and so on.
        public var level: Int
        /// The named destination the entry leads to, when it names one.
        public var destination: String?
        /// The page the entry leads to, counted from 0, when it gives a page directly.
        public var pageIndex: Int?
    }
}
