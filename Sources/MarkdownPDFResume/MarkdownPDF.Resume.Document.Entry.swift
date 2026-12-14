import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// One entry of a section of your own.
    struct Entry: Codable, Equatable, Sendable {
        /// The heading of the entry.
        public var title: String
        /// Shown after the title, in brackets.
        public var subtitle: String?
        /// An address the title links to.
        public var url: String?
        /// Points about it, shown as a list.
        public var details: [String]
        /// The technologies used, shown on one line.
        public var technologies: [String]

        /// An entry from its parts.
        public init(
            title: String,
            subtitle: String? = nil,
            url: String? = nil,
            details: [String] = [],
            technologies: [String] = [],
        ) {
            self.title = title
            self.subtitle = subtitle
            self.url = url
            self.details = details
            self.technologies = technologies
        }

        /// Decodes an entry, taking a missing list as empty.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decode(String.self, forKey: .title)
            subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle)
            url = try container.decodeIfPresent(String.self, forKey: .url)
            details = try container.decodeArrayIfPresent(String.self, forKey: .details)
            technologies = try container.decodeArrayIfPresent(String.self, forKey: .technologies)
        }
    }
}
