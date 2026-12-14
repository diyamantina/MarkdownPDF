import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// A word: text with no space in it, and the box its characters advance through.
    ///
    /// The widths are the ones the fonts declare in the file, which is what a viewer
    /// advances by, so a word box that leaves the page or runs into its neighbor
    /// shows a layout or a width table that is wrong. The text of an `/ActualText`
    /// span is one word, spaces included, over the box of what the span draws.
    struct Word: Equatable, Sendable {
        /// The left end of the baseline, in points from the left edge of the page.
        public var x: Double
        /// The baseline, in points from the bottom edge of the page.
        public var y: Double
        /// The advance of the word, in points.
        public var width: Double
        /// The largest font size in the word.
        public var fontSize: Double
        /// The characters of the word, in reading order.
        public var text: String
    }
}
