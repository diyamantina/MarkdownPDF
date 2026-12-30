public extension MarkdownPDF.Render.Report.LostPicture {
    /// Why a picture is not drawn.
    enum Reason: Equatable, Sendable {
        /// It stands in a quotation, a list or a table of a note, of which only the words are set.
        case withinNote
        /// Its address leads to the web, and nothing is loaded from there.
        case remote
        /// There is no file at its address, or it cannot be read.
        case unreadable
        /// Its file is no JPEG or PNG, or it is damaged.
        case unsupported
    }
}
