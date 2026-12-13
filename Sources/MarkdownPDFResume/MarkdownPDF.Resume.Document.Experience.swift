import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    struct Experience: Codable, Equatable, Sendable {
        public var organization: String
        public var url: String?
        public var location: String?
        public var title: String
        public var start: String
        public var end: String
        public var summary: String?
        public var highlights: [String]
        public var technologies: [String]
        public var projects: [Project]

        public init(
            organization: String,
            url: String? = nil,
            location: String? = nil,
            title: String,
            start: String,
            end: String,
            summary: String? = nil,
            highlights: [String] = [],
            technologies: [String] = [],
            projects: [Project] = [],
        ) {
            self.organization = organization
            self.url = url
            self.location = location
            self.title = title
            self.start = start
            self.end = end
            self.summary = summary
            self.highlights = highlights
            self.technologies = technologies
            self.projects = projects
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            organization = try container.decode(String.self, forKey: .organization)
            url = try container.decodeIfPresent(String.self, forKey: .url)
            location = try container.decodeIfPresent(String.self, forKey: .location)
            title = try container.decode(String.self, forKey: .title)
            start = try container.decode(String.self, forKey: .start)
            end = try container.decode(String.self, forKey: .end)
            summary = try container.decodeIfPresent(String.self, forKey: .summary)
            highlights = try container.decodeArrayIfPresent(String.self, forKey: .highlights)
            technologies = try container.decodeArrayIfPresent(String.self, forKey: .technologies)
            projects = try container.decodeArrayIfPresent(Project.self, forKey: .projects)
        }
    }
}
