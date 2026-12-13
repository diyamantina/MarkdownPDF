import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Resume.Document {
    public struct Link: Codable, Equatable, Sendable {
        public var label: String
        public var url: String

        public init(label: String, url: String) {
            self.label = label
            self.url = url
        }
    }
}
