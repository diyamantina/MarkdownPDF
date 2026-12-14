import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// A link of the contact line.
    struct Link: Codable, Equatable, Sendable {
        /// The text shown.
        public var label: String
        /// The address it leads to.
        public var url: String

        /// A link from its text and address.
        public init(label: String, url: String) {
            self.label = label
            self.url = url
        }
    }
}
