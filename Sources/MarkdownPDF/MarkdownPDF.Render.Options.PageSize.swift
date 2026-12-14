import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// The size of a page, in points (72 to the inch). The named sizes are upright: the width is the shorter side.
    struct PageSize: Equatable, Sendable {
        /// The width, in points.
        public var width: Double
        /// The height, in points.
        public var height: Double

        /// A page of any size, in points. Give a width greater than the height for a page on its side.
        public init(width: Double, height: Double) {
            self.width = width
            self.height = height
        }

        /// ISO A0, 841 by 1189 millimetres.
        public static let a0 = PageSize(width: 2383.94, height: 3370.39)
        /// ISO A1, 594 by 841 millimetres.
        public static let a1 = PageSize(width: 1683.78, height: 2383.94)
        /// ISO A2, 420 by 594 millimetres.
        public static let a2 = PageSize(width: 1190.55, height: 1683.78)
        /// ISO A3, 297 by 420 millimetres.
        public static let a3 = PageSize(width: 841.89, height: 1190.55)
        /// ISO A4, 210 by 297 millimetres.
        public static let a4 = PageSize(width: 595.28, height: 841.89)
        /// ISO A5, 148 by 210 millimetres.
        public static let a5 = PageSize(width: 419.53, height: 595.28)
        /// ISO A6, 105 by 148 millimetres.
        public static let a6 = PageSize(width: 297.64, height: 419.53)
        /// US Letter, 8.5 by 11 inches.
        public static let letter = PageSize(width: 612, height: 792)
        /// US Legal, 8.5 by 14 inches.
        public static let legal = PageSize(width: 612, height: 1008)
        /// US Tabloid, 11 by 17 inches.
        public static let tabloid = PageSize(width: 792, height: 1224)
    }
}
