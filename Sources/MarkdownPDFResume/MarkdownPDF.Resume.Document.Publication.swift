import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// A published work.
    struct Publication: Codable, Equatable, Sendable {
        /// The title, the heading of the entry.
        public var title: String
        /// Where it appeared, shown after the title.
        public var venue: String?
        /// When it appeared, as it is to be shown.
        public var date: String?
        /// An address the title links to.
        public var url: String?
        /// Points about it, shown as a list.
        public var details: [String]

        /// A published work from its parts.
        public init(
            title: String,
            venue: String? = nil,
            date: String? = nil,
            url: String? = nil,
            details: [String] = [],
        ) {
            self.title = title
            self.venue = venue
            self.date = date
            self.url = url
            self.details = details
        }

        /// Decodes a published work, taking missing details as none.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decode(String.self, forKey: .title)
            venue = try container.decodeIfPresent(String.self, forKey: .venue)
            date = try container.decodeIfPresent(String.self, forKey: .date)
            url = try container.decodeIfPresent(String.self, forKey: .url)
            details = try container.decodeArrayIfPresent(String.self, forKey: .details)
        }
    }
}
