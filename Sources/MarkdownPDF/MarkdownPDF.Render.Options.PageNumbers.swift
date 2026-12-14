import Foundation

public extension MarkdownPDF.Render.Options {
    /// Controls page number footers.
    ///
    /// The default value is ``disabled``. When enabled, each page carries its number
    /// in the bottom margin, in a small size of the document's regular font role
    /// (so embedded-font and bundled DejaVu documents draw it in the same face as
    /// the body). The footer is decoration: it is marked as an artifact when
    /// tagged PDF or a conformance profile is active, and it never enters the body
    /// area. The bottom margin must be at least twice the footer size
    /// (`0.8 * baseFontSize`) or rendering throws
    /// ``MarkdownPDF/Render/Failure/pageNumbersNeedBottomMargin(minimum:actual:)``.
    ///
    /// The same printed numbers appear in the generated table of contents and the
    /// index, so a custom ``firstPageNumber`` or roman ``format`` keeps all three in
    /// agreement. Internal links always target the physical page. A
    /// ``MarkdownPDF/Render/Options/cover`` is physical page 1 and is not numbered: the page after it
    /// prints ``firstPageNumber``.
    struct PageNumbers: Equatable, Sendable {
        /// Whether pages are numbered.
        public var isEnabled: Bool
        /// Where in the bottom margin the number stands.
        public var position: Position
        /// How the number is written.
        public var format: Format
        /// The printed number of the first page. Defaults to 1.
        public var firstPageNumber: Int
        /// Leaves the first page without a footer, for example a title page. The first
        /// page still counts: the second page prints `firstPageNumber + 1`. With a
        /// ``MarkdownPDF/Render/Options/cover`` the first page is the one after the cover, because the
        /// cover is never numbered.
        public var skipsFirstPage: Bool

        /// Page numbering from its parts.
        public init(
            isEnabled: Bool,
            position: Position = .bottomCenter,
            format: Format = .plain,
            firstPageNumber: Int = 1,
            skipsFirstPage: Bool = false,
        ) {
            self.isEnabled = isEnabled
            self.position = position
            self.format = format
            self.firstPageNumber = firstPageNumber
            self.skipsFirstPage = skipsFirstPage
        }

        /// No page numbers.
        public static let disabled = PageNumbers(isEnabled: false)
        /// Plain numbers, centred at the bottom.
        public static let enabled = PageNumbers(isEnabled: true)
    }
}
