import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume.Document {
    /// Skills under one name, shown on one line. A group with no items is not shown.
    struct SkillGroup: Codable, Equatable, Sendable {
        /// The name of the group.
        public var name: String
        /// The skills.
        public var items: [String]

        /// A group from its name and skills.
        public init(name: String, items: [String] = []) {
            self.name = name
            self.items = items
        }

        /// Decodes a group, taking missing items as none.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            items = try container.decodeArrayIfPresent(String.self, forKey: .items)
        }
    }
}
