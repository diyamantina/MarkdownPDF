import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Inspect.Reader {
    /// A link annotation: the rectangle that responds, and where it leads.
    public struct Link: Equatable, Sendable {
        public var x: Double
        public var y: Double
        public var width: Double
        public var height: Double
        public var target: LinkTarget
        /// The annotation's `/StructParent`, the key of its entry in the parent tree, or nil when it has none.
        public var structParent: Int?
        /// The annotation's `/QuadPoints`: eight numbers for each region the link is active in (ISO 32000-1, Table 173), or empty when
        /// the entry is absent and the rectangle is the region.
        public var quadPoints: [Double] = []
    }
}
