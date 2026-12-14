import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// A project, on its own or under a position.
    struct Project: Codable, Equatable, Sendable {
        /// The heading of the project.
        public var name: String
        /// An address the name links to.
        public var url: String?
        /// The part played in it, shown after the name.
        public var role: String?
        /// A paragraph about it.
        public var summary: String?
        /// Points about it, shown as a list.
        public var highlights: [String]
        /// The technologies used, shown on one line.
        public var technologies: [String]

        /// A project from its parts.
        public init(
            name: String,
            url: String? = nil,
            role: String? = nil,
            summary: String? = nil,
            highlights: [String] = [],
            technologies: [String] = [],
        ) {
            self.name = name
            self.url = url
            self.role = role
            self.summary = summary
            self.highlights = highlights
            self.technologies = technologies
        }

        /// Decodes a project, taking a missing list as empty.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            url = try container.decodeIfPresent(String.self, forKey: .url)
            role = try container.decodeIfPresent(String.self, forKey: .role)
            summary = try container.decodeIfPresent(String.self, forKey: .summary)
            highlights = try container.decodeArrayIfPresent(String.self, forKey: .highlights)
            technologies = try container.decodeArrayIfPresent(String.self, forKey: .technologies)
        }
    }
}
