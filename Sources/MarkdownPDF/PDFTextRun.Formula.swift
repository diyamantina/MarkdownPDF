import Foundation

extension PDFTextRun {
    /// The inline formula a run is a piece of. All the runs one formula draws carry the same one, so a tagged document can put them in
    /// one `Formula` element.
    struct Formula {
        /// Tells two formulas apart, two of the same text included. It is not written to the file.
        let id = UUID()
        /// The spoken form of the whole formula.
        let spoken: String
        /// Whether any part of it is drawn as text. Only text carries a link annotation, so only then does a link go around the formula.
        let drawsText: Bool
    }
}
