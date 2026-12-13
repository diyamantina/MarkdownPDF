import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    struct Publication: Codable, Equatable, Sendable {
        public var title: String
        public var venue: String?
        public var date: String?
        public var url: String?
        public var details: [String]

        public init(
            title: String,
            venue: String? = nil,
            date: String? = nil,
            url: String? = nil,
            details: [String] = [],
        ) {
            self.title = title
            self.venue = venue
            self.date = date
            self.url = url
            self.details = details
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decode(String.self, forKey: .title)
            venue = try container.decodeIfPresent(String.self, forKey: .venue)
            date = try container.decodeIfPresent(String.self, forKey: .date)
            url = try container.decodeIfPresent(String.self, forKey: .url)
            details = try container.decodeArrayIfPresent(String.self, forKey: .details)
        }
    }
}
