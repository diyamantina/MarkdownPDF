import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Render.Options {
    public struct ElementStyle: Equatable, Sendable {
        public var fontRole: FontRole
        public var sizeMultiplier: Double
        public var lineHeightMultiplier: Double
        public var color: MarkdownPDF.Style.Color
        public var backgroundColor: MarkdownPDF.Style.Color?
        public var borderColor: MarkdownPDF.Style.Color?
        public var underline: Bool
        public var spacingBeforeMultiplier: Double
        public var spacingAfterMultiplier: Double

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
