import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// One position held.
    struct Experience: Codable, Equatable, Sendable {
        /// The employer or organization, which begins the heading.
        public var organization: String
        /// An address the organization's name links to.
        public var url: String?
        /// Where the work was.
        public var location: String?
        /// The position held.
        public var title: String
        /// When it began, as it is to be shown.
        public var start: String
        /// When it ended, as it is to be shown.
        public var end: String
        /// A paragraph about the work.
        public var summary: String?
        /// Points about it, shown as a list.
        public var highlights: [String]
        /// The technologies used, shown on one line.
        public var technologies: [String]
        /// Projects done in this position, shown under it.
        public var projects: [Project]

        /// A position from its parts.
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

        /// Decodes a position, taking a missing list as empty.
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
