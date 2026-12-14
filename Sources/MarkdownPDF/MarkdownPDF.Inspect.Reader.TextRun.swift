import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// A piece of text shown by one operator, where it was drawn.
    struct TextRun: Equatable, Sendable {
        /// The left end of the baseline, in points from the left edge of the page.
        public var x: Double
        /// The baseline, in points from the bottom edge of the page.
        public var y: Double
        /// The advance of the text, from the widths the font declares, in points. The
        /// spaces that end the text are part of it.
        public var width: Double
        /// The font size, in points.
        public var fontSize: Double
        /// The base font name of the font, such as `Helvetica` or `ABCDEF+DejaVuSans`.
        public var fontName: String
        /// The text shown, in reading order.
        public var text: String
    }
}
