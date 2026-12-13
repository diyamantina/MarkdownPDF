import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Resume.Document {
    public struct Basics: Codable, Equatable, Sendable {
        public var name: String
        public var headline: String?
        public var location: String?
        public var email: String?
        public var phone: String?
        public var links: [Link]

        public init(
            name: String,
            headline: String? = nil,
            location: String? = nil,
            email: String? = nil,
            phone: String? = nil,
            links: [Link] = [],
        ) {
            self.name = name
            self.headline = headline
            self.location = location
            self.email = email
            self.phone = phone
            self.links = links
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            headline = try container.decodeIfPresent(String.self, forKey: .headline)
            location = try container.decodeIfPresent(String.self, forKey: .location)
            email = try container.decodeIfPresent(String.self, forKey: .email)
            phone = try container.decodeIfPresent(String.self, forKey: .phone)
            links = try container.decodeArrayIfPresent(Link.self, forKey: .links)
        }
    }
}
