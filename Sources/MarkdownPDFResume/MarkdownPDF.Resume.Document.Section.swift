import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Resume.Document {
    public struct Section: Codable, Equatable, Sendable {
        public var title: String
        public var entries: [Entry]

        public init(title: String, entries: [Entry] = []) {
            self.title = title
            self.entries = entries
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decode(String.self, forKey: .title)
            entries = try container.decodeArrayIfPresent(Entry.self, forKey: .entries)
        }
    }
}
