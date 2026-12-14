import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls opt-in TeX-style math parsing and PDF drawing.
    ///
    /// The default value is ``disabled`` so CommonMark dollar-sign text remains
    /// literal. When enabled, `$...$` and `$$...$$` are parsed by a Pure Swift
    /// TeX-subset parser. Supported inline formulas render as positioned PDF
    /// text, supported display formulas add rule rectangles for fractions and
    /// radicals, and unsupported input renders its original source visibly.
    /// Use ``fontBacked`` to require the styled math role to use an embedded
    /// OpenType font with a `MATH` table instead of the base-font fallback.
    struct MathTypesetting: Equatable, Sendable {
        /// Whether formulas are read and set.
        public var isEnabled: Bool
        /// Which faces they may be set in.
        public var fontRequirement: FontRequirement

        /// Formula setting from its parts.
        public init(isEnabled: Bool, fontRequirement: FontRequirement = .fallbackAllowed) {
            self.isEnabled = isEnabled
            self.fontRequirement = fontRequirement
        }

        /// True when formulas are on and need an embedded math face.
        public var requiresEmbeddedMathFont: Bool {
            isEnabled && fontRequirement == .embeddedMathFont
        }

        /// Dollar signs are ordinary text.
        public static let disabled = MathTypesetting(isEnabled: false)
        /// Formulas are set, in whatever face can.
        public static let enabled = MathTypesetting(isEnabled: true)
        /// Formulas are set in an embedded math face, and the render fails without one.
        public static let fontBacked = MathTypesetting(isEnabled: true, fontRequirement: .embeddedMathFont)
    }
}
