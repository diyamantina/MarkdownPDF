import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    struct Link: Codable, Equatable, Sendable {
        public var label: String
        public var url: String

        public init(label: String, url: String) {
            self.label = label
            self.url = url
        }
    }
}
