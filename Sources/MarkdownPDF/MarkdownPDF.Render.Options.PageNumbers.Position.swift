public extension MarkdownPDF.Render.Options.PageNumbers {
    /// Where the number stands in the bottom margin.
    enum Position: Equatable, Sendable {
        /// Centered between the left and right margins.
        case bottomCenter
        /// On the outside edge of facing pages: the right margin on odd printed
        /// numbers (right-hand pages) and the left margin on even ones.
        case bottomOutside
        /// Aligned to the right margin.
        case bottomRight
    }
}
