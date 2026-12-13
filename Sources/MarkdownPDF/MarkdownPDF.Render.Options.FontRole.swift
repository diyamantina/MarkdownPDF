import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    enum FontRole: Equatable, Sendable {
        case regular
        case bold
        case italic
        case monospaced
    }
}
