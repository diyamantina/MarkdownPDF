import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume {
    /// A resume as data. In JSON only `basics` is required; a list that is left out is empty.
    struct Document: Codable, Equatable, Sendable {
        /// Who the resume is about and how to reach them.
        public var basics: Basics
        /// The opening paragraphs, one value each.
        public var summary: [String]
        /// The positions held, in the order to show them.
        public var experience: [Experience]
        /// The studies, in the order to show them.
        public var education: [Education]
        /// Projects that stand on their own.
        public var projects: [Project]
        /// Published work.
        public var publications: [Publication]
        /// Skills in named groups.
        public var skills: [SkillGroup]
        /// Further sections with titles of your own, shown after the others.
        public var sections: [Section]

        /// A resume from its parts.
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

        /// Decodes a resume, taking a missing list as empty.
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
