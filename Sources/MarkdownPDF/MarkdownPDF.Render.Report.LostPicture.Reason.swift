public extension MarkdownPDF.Render.Report.LostPicture {
    /// Why a picture is not drawn.
    enum Reason: Equatable, Sendable {
        /// It is not alone in its paragraph: it stands among words, in a heading, in a table or in a note.
        case withinText
        /// Its address leads to the web, and nothing is loaded from there.
        case remote
        /// There is no file at its address, or it cannot be read.
        case unreadable
        /// Its file is no JPEG or PNG, or it is damaged.
        case unsupported
    }
}
