import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    enum ElementRole: CaseIterable, Hashable, Sendable {
        case body
        case paragraph
        case heading1
        case heading2
        case heading3
        case heading4
        case heading5
        case heading6
        case blockQuote
        case list
        case listMarker
        case link
        case inlineCode
        case inlineMath
        case displayMath
        case codeBlock
        case tableHeader
        case tableCell
        case thematicBreak
        case footnote
        case html
        case imagePlaceholder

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
