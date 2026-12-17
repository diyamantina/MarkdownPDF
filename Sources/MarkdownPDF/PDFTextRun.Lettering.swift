extension PDFTextRun {
    /// Letters made heavier or slanted from the one face a text has.
    ///
    /// A bold face of its own would be another font in the file, and one with other widths would move the rest of the line. An outline around the filled
    /// letters, and a slanted matrix, work for every face and leave each letter where it is.
    enum Lettering {
        case plain
        case bold
        case slanted

        /// The width of the outline of a bold letter, as a part of the size. It adds about a third to the stems of Courier, which are a twentieth of the size.
        static let outline = 0.03
        /// How far a slanted letter leans for each point of its height: the tangent of 12 degrees, the angle of Courier Oblique.
        static let slant = 0.2126

        func apply(to operators: [PDFContentStream.Operator], size: Double, color: MarkdownPDF.Style.Color) -> [PDFContentStream.Operator] {
            switch self {
            case .plain:
                operators
            case .bold:
                operators.flatMap { element in
                    switch element {
                    case .beginText:
                        [element, .setStrokeColor(color), .setLineWidth(size * Self.outline), .setTextRenderingMode(2)]
                    case .endText:
                        [.setTextRenderingMode(0), element]
                    default:
                        [element]
                    }
                }
            case .slanted:
                operators.map { element in
                    guard case let .moveText(x, y) = element else {
                        return element
                    }
                    return .setTextMatrix(a: 1, b: 0, c: Self.slant, d: 1, e: x, f: y)
                }
            }
        }
    }
}
