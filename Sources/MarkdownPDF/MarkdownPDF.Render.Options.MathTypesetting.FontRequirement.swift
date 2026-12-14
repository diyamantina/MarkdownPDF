import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options.MathTypesetting {
    /// Which faces formulas may be set in.
    enum FontRequirement: Equatable, Sendable {
        /// Any face, the base fonts included.
        case fallbackAllowed
        /// Only an embedded face with an OpenType `MATH` table.
        case embeddedMathFont
    }
}
