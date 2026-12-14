import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// How one kind of element looks. Sizes and spaces are multiples of a font size, so a theme grows with the base size.
    struct ElementStyle: Equatable, Sendable {
        /// Which of the four faces the element is set in.
        public var fontRole: FontRole
        /// The font size, as a multiple of the base font size.
        public var sizeMultiplier: Double
        /// The distance from one baseline to the next, as a multiple of the element's font size.
        public var lineHeightMultiplier: Double
        /// The colour of the text.
        public var color: MarkdownPDF.Style.Color
        /// The fill behind the element, or nil for none.
        public var backgroundColor: MarkdownPDF.Style.Color?
        /// The colour of the element's rule or border, or nil where it has none or takes its text colour.
        public var borderColor: MarkdownPDF.Style.Color?
        /// Whether the text is underlined.
        public var underline: Bool
        /// The space above the element, as a multiple of a font size.
        public var spacingBeforeMultiplier: Double
        /// The space below the element, as a multiple of a font size.
        public var spacingAfterMultiplier: Double

        /// A style in `fontRole` and `color`; everything else has a default.
        public init(
            fontRole: FontRole,
            sizeMultiplier: Double = 1,
            lineHeightMultiplier: Double = 1.24,
            color: MarkdownPDF.Style.Color,
            backgroundColor: MarkdownPDF.Style.Color? = nil,
            borderColor: MarkdownPDF.Style.Color? = nil,
            underline: Bool = false,
            spacingBeforeMultiplier: Double = 0,
            spacingAfterMultiplier: Double = 0,
        ) {
            self.fontRole = fontRole
            self.sizeMultiplier = sizeMultiplier
            self.lineHeightMultiplier = lineHeightMultiplier
            self.color = color
            self.backgroundColor = backgroundColor
            self.borderColor = borderColor
            self.underline = underline
            self.spacingBeforeMultiplier = spacingBeforeMultiplier
            self.spacingAfterMultiplier = spacingAfterMultiplier
        }
    }
}
