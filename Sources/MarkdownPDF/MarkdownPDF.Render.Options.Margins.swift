import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// The space between the edges of the page and its content, in points.
    struct Margins: Equatable, Sendable {
        /// The space above.
        public var top: Double
        /// The space on the right.
        public var right: Double
        /// The space below, where page numbers are drawn.
        public var bottom: Double
        /// The space on the left.
        public var left: Double

        /// Margins from the four widths.
        public init(
            top: Double,
            right: Double,
            bottom: Double,
            left: Double,
        ) {
            self.top = top
            self.right = right
            self.bottom = bottom
            self.left = left
        }

        /// 54 points (three quarters of an inch) on every side.
        public static let standard = Margins(top: 54, right: 54, bottom: 54, left: 54)
    }
}
