import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options.MathTypesetting {
    enum FontRequirement: Equatable, Sendable {
        case fallbackAllowed
        case embeddedMathFont
    }
}
