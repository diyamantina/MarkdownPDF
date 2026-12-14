import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// A section with a title of your own. One with no entries is not shown.
    struct Section: Codable, Equatable, Sendable {
        /// The heading of the section.
        public var title: String
        /// What it holds, in the order to show it.
        public var entries: [Entry]

        /// A section from its title and entries.
        public init(title: String, entries: [Entry] = []) {
            self.title = title
            self.entries = entries
        }

        /// Decodes a section, taking missing entries as none.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decode(String.self, forKey: .title)
            entries = try container.decodeArrayIfPresent(Entry.self, forKey: .entries)
        }
    }
}
