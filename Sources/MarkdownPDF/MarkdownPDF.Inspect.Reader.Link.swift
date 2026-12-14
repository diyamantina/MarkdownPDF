import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// A link annotation: the rectangle that responds, and where it leads.
    struct Link: Equatable, Sendable {
        /// The left edge of the rectangle, in points from the left edge of the page.
        public var x: Double
        /// The bottom edge of the rectangle, in points from the bottom edge of the page.
        public var y: Double
        /// The width of the rectangle, in points.
        public var width: Double
        /// The height of the rectangle, in points.
        public var height: Double
        /// Where the link leads.
        public var target: LinkTarget
        /// The annotation's `/StructParent`, the key of its entry in the parent tree, or nil when it has none.
        public var structParent: Int?
        /// The annotation's `/QuadPoints`: eight numbers for each region the link is active in (ISO 32000-1, Table 173), or empty when
        /// the entry is absent and the rectangle is the region.
        public var quadPoints: [Double] = []
    }
}
