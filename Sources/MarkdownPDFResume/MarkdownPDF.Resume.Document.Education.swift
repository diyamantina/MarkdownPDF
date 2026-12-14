import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// One course of study.
    struct Education: Codable, Equatable, Sendable {
        /// The school or university.
        public var institution: String
        /// An address the institution's name links to.
        public var url: String?
        /// The degree, the heading of the entry.
        public var degree: String
        /// The subject, shown after the degree.
        public var field: String?
        /// When it began, as it is to be shown.
        public var start: String?
        /// When it ended, as it is to be shown.
        public var end: String?
        /// Points about it, shown as a list.
        public var details: [String]

        /// A course of study from its parts.
        public init(
            institution: String,
            url: String? = nil,
            degree: String,
            field: String? = nil,
            start: String? = nil,
            end: String? = nil,
            details: [String] = [],
        ) {
            self.institution = institution
            self.url = url
            self.degree = degree
            self.field = field
            self.start = start
            self.end = end
            self.details = details
        }

        /// Decodes a course of study, taking missing details as none.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            institution = try container.decode(String.self, forKey: .institution)
            url = try container.decodeIfPresent(String.self, forKey: .url)
            degree = try container.decode(String.self, forKey: .degree)
            field = try container.decodeIfPresent(String.self, forKey: .field)
            start = try container.decodeIfPresent(String.self, forKey: .start)
            end = try container.decodeIfPresent(String.self, forKey: .end)
            details = try container.decodeArrayIfPresent(String.self, forKey: .details)
        }
    }
}
