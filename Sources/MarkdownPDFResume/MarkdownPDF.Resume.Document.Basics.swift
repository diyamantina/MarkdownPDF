import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// The head of a resume: the name, a headline and the contact line.
    struct Basics: Codable, Equatable, Sendable {
        /// The person's name, the title of the document.
        public var name: String
        /// What they do, shown under the name.
        public var headline: String?
        /// Where they are, shown in the contact line.
        public var location: String?
        /// Their address, shown as itself and linked. A leading `mailto:` is allowed.
        public var email: String?
        /// Their telephone number.
        public var phone: String?
        /// Further links of the contact line.
        public var links: [Link]

        /// A head from its parts.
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

        /// Decodes a head, taking missing links as none.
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
