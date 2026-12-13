import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    struct Project: Codable, Equatable, Sendable {
        public var name: String
        public var url: String?
        public var role: String?
        public var summary: String?
        public var highlights: [String]
        public var technologies: [String]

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
