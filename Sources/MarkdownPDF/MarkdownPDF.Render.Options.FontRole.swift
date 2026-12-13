import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Render.Options {
    public enum FontRole: Equatable, Sendable {
        case regular
        case bold
        case italic
        case monospaced
    }
}
