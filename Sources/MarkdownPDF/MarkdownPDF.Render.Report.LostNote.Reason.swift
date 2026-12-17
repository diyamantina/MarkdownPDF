public extension MarkdownPDF.Render.Report.LostNote {
    /// Why the text of a note is not drawn.
    enum Reason: Equatable, Sendable {
        /// An earlier note of the same source has this label. Every reference leads to that one.
        case labelIsTaken
        /// Nothing in the text refers to it, so it has no number and no place.
        case notReferenced
    }
}
