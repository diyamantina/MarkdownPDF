import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    struct Entry: Codable, Equatable, Sendable {
        public var title: String
        public var subtitle: String?
        public var url: String?
        public var details: [String]
        public var technologies: [String]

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
