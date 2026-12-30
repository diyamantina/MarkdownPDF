import Foundation

extension PDFTextRun {
    /// The object within a line that a run is a piece of, a formula or a picture. All the runs one object draws carry the same one, so a tagged
    /// document can put them in one element.
    struct Formula {
        /// Tells two objects apart, two of the same words included. It is not written to the file.
        let id = UUID()
        /// The spoken form of the whole object.
        let spoken: String
        /// What it is in a tagged document: a formula or a figure.
        var role = PDFTaggedContent.Role.formula
    }
}
