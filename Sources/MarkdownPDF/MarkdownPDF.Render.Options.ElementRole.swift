import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// A kind of element on the page that a theme styles.
    enum ElementRole: CaseIterable, Hashable, Sendable {
        /// The style used for a role a theme has no entry for.
        case body
        /// A paragraph of running text.
        case paragraph
        /// A heading of level 1.
        case heading1
        /// A heading of level 2.
        case heading2
        /// A heading of level 3.
        case heading3
        /// A heading of level 4.
        case heading4
        /// A heading of level 5.
        case heading5
        /// A heading of level 6.
        case heading6
        /// A block quotation.
        case blockQuote
        /// A list.
        case list
        /// The bullet or number of a list item.
        case listMarker
        /// The text of a link.
        case link
        /// Code within a line.
        case inlineCode
        /// A formula within a line.
        case inlineMath
        /// A formula set on lines of its own.
        case displayMath
        /// A block of code.
        case codeBlock
        /// A cell of a table's header row.
        case tableHeader
        /// Any other table cell.
        case tableCell
        /// A thematic break, the rule between parts of a text.
        case thematicBreak
        /// A footnote.
        case footnote
        /// Raw HTML in the source.
        case html
        /// What stands in the place of an image.
        case imagePlaceholder

        /// The role of a heading of `level`. A level outside 1 to 5 gives ``heading6``.
        public static func heading(level: Int) -> ElementRole {
            switch level {
            case 1:
                .heading1
            case 2:
                .heading2
            case 3:
                .heading3
            case 4:
                .heading4
            case 5:
                .heading5
            default:
                .heading6
            }
        }
    }
}
