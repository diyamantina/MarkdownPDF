import Foundation
@_exported import MarkdownPDFNamespace

public extension MarkdownPDF.Style {
    /// A colour as red, green and blue, each from 0 to 1, written to the PDF as DeviceRGB.
    struct Color: Equatable, Sendable {
        /// The red part.
        public var red: Double
        /// The green part.
        public var green: Double
        /// The blue part.
        public var blue: Double

        /// A colour from its three parts, taken as given.
        public init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        /// Black.
        public static let black = Color(red: 0, green: 0, blue: 0)
        /// White.
        public static let white = Color(red: 1, green: 1, blue: 1)
        /// The dark blue of links on a light page.
        public static let link = Color(red: 0.05, green: 0.24, blue: 0.62)
        /// A dark grey.
        public static let gray = Color(red: 0.35, green: 0.35, blue: 0.35)
        static let sourceCodeKeyword = Color(red: 0.05, green: 0.2, blue: 0.55)
        static let sourceCodeString = Color(red: 0.5, green: 0.18, blue: 0.05)
        static let sourceCodeNumber = Color(red: 0.34, green: 0.18, blue: 0.55)
        static let sourceCodeComment = Color(red: 0.28, green: 0.38, blue: 0.28)
        static let sourceCodeOperator = Color(red: 0.18, green: 0.22, blue: 0.26)
        static let sourceCodePunctuation = Color(red: 0.2, green: 0.2, blue: 0.2)
        static let sourceCodeType = Color(red: 0, green: 0.36, blue: 0.42)
        static let sourceCodeFunction = Color(red: 0.1, green: 0.34, blue: 0.62)
        static let sourceCodeProperty = Color(red: 0.36, green: 0.3, blue: 0)
        static let sourceCodeAttribute = Color(red: 0.48, green: 0.1, blue: 0.42)
        static let sourceCodeInserted = Color(red: 0, green: 0.36, blue: 0.12)
        static let sourceCodeDeleted = Color(red: 0.6, green: 0.08, blue: 0.08)
    }
}
