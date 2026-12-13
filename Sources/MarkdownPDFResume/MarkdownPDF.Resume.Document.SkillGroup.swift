import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Resume.Document {
    public struct SkillGroup: Codable, Equatable, Sendable {
        public var name: String
        public var items: [String]

        public init(name: String, items: [String] = []) {
            self.name = name
            self.items = items
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            items = try container.decodeArrayIfPresent(String.self, forKey: .items)
        }
    }
}
