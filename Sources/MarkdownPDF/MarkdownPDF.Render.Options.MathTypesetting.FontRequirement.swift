import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Render.Options.MathTypesetting {
    public enum FontRequirement: Equatable, Sendable {
        case fallbackAllowed
        case embeddedMathFont
    }
}
