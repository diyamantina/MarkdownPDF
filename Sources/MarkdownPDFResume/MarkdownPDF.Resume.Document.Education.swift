import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Resume.Document {
    public struct Education: Codable, Equatable, Sendable {
        public var institution: String
        public var url: String?
        public var degree: String
        public var field: String?
        public var start: String?
        public var end: String?
        public var details: [String]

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
