import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Inspect.Reader {
    /// The annotation an object reference (`/Type /OBJR`) of a structure element points to (ISO 32000-1, 14.7.4.3).
    public struct AnnotationReference: Equatable, Sendable {
        /// The annotation's `/Subtype`, such as `Link`.
        public var subtype: String
        /// Where it leads, when it is a link with an address or a destination.
        public var target: LinkTarget?
        /// The annotation's `/StructParent`, or nil when it has none.
        public var structParent: Int?
        /// The annotation's `/QuadPoints`, or empty when it has none.
        public var quadPoints: [Double] = []
    }
}
