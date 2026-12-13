import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Resume {
    public struct Document: Codable, Equatable, Sendable {
        public var basics: Basics
        public var summary: [String]
        public var experience: [Experience]
        public var education: [Education]
        public var projects: [Project]
        public var publications: [Publication]
        public var skills: [SkillGroup]
        public var sections: [Section]

        public init(
            basics: Basics,
            summary: [String] = [],
            experience: [Experience] = [],
            education: [Education] = [],
            projects: [Project] = [],
            publications: [Publication] = [],
            skills: [SkillGroup] = [],
            sections: [Section] = [],
        ) {
            self.basics = basics
            self.summary = summary
            self.experience = experience
            self.education = education
            self.projects = projects
            self.publications = publications
            self.skills = skills
            self.sections = sections
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            basics = try container.decode(Basics.self, forKey: .basics)
            summary = try container.decodeArrayIfPresent(String.self, forKey: .summary)
            experience = try container.decodeArrayIfPresent(Experience.self, forKey: .experience)
            education = try container.decodeArrayIfPresent(Education.self, forKey: .education)
            projects = try container.decodeArrayIfPresent(Project.self, forKey: .projects)
            publications = try container.decodeArrayIfPresent(Publication.self, forKey: .publications)
            skills = try container.decodeArrayIfPresent(SkillGroup.self, forKey: .skills)
            sections = try container.decodeArrayIfPresent(Section.self, forKey: .sections)
        }

    }
}
