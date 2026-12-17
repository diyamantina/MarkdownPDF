import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls whether the portable renderer inserts a generated table of contents.
    struct TableOfContents: Equatable, Sendable {
        /// Whether contents are written.
        public var isEnabled: Bool
        /// The heading of the contents. The default is empty: the word of the language, ``Words/tableOfContents``.
        public var title: String
        /// The deepest heading level listed, 1 to 6.
        public var maximumDepth: Int

        /// Contents from their parts. A depth outside 1 to 6 is brought within it.
        public init(
            isEnabled: Bool,
            title: String = "",
            maximumDepth: Int = 6,
        ) {
            self.isEnabled = isEnabled
            self.title = title
            self.maximumDepth = max(1, min(6, maximumDepth))
        }

        /// No table of contents.
        public static let disabled = TableOfContents(isEnabled: false)
        /// Contents of every heading level.
        public static let enabled = TableOfContents(isEnabled: true)
    }
}
