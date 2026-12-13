public extension MarkdownPDF.Render.Options.PageNumbers {
    /// How the number is written.
    enum Format: Equatable, Sendable {
        /// `1`
        case plain
        /// `Page 1 of N`, where `N` is the printed number of the last page
        /// (`firstPageNumber + pageCount - 1`). Table of contents and index
        /// references print the plain number.
        case ofTotal
        /// `i`, `ii`, `iii`, for front matter. A number outside `1 ... 3999`
        /// prints as decimal.
        case romanLowercase
    }
}
