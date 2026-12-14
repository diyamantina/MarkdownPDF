import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// An element of the structure tree of a tagged document.
    struct StructureElement: Equatable, Sendable {
        /// The structure type (`/S`), such as `Document`, `H1`, `P` or `Figure`.
        public var type: String
        /// The alternate description (`/Alt`), when the element has one.
        public var alternateText: String?
        /// How many pieces of marked page content the element holds directly.
        public var markedContentCount: Int
        /// The annotations the element holds by object reference, in order.
        public var annotations: [AnnotationReference] = []
        /// The elements directly under this one, in order.
        public var children: [StructureElement]

        /// The element and everything under it, parents before children.
        public var flattened: [StructureElement] {
            [self] + children.flatMap(\.flattened)
        }
    }
}
