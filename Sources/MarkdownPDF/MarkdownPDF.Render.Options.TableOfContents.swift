import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls whether the portable renderer inserts a generated table of contents.
    struct TableOfContents: Equatable, Sendable {
        public var isEnabled: Bool
        public var title: String
        public var maximumDepth: Int

        public init(
            isEnabled: Bool,
            title: String = "Table of Contents",
            maximumDepth: Int = 6,
        ) {
            self.isEnabled = isEnabled
            self.title = title
            self.maximumDepth = max(1, min(6, maximumDepth))
        }

        public static let disabled = TableOfContents(isEnabled: false)
        public static let enabled = TableOfContents(isEnabled: true)
    }
}
