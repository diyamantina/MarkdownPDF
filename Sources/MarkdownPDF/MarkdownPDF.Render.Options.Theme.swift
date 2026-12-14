import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// A complete document theme resolved by the portable renderer.
    ///
    /// Sizes, line heights, and spacing are multipliers of ``baseFontSize``.
    /// Colors are emitted as PDF DeviceRGB values. The default theme preserves
    /// the renderer's historical output and does not draw an explicit page
    /// background, so default PDFs remain byte-stable.
    struct Theme: Equatable, Sendable {
        /// The colours the theme is made from.
        public var palette: Palette
        /// The fill of every page, or nil to draw none.
        public var pageBackground: MarkdownPDF.Style.Color?
        /// The style of each role. A role that is missing takes the body style.
        public var elements: [ElementRole: ElementStyle]
        /// The colours of highlighted code.
        public var codeSyntax: CodeSyntaxTheme

        /// A theme from its parts.
        public init(
            palette: Palette,
            pageBackground: MarkdownPDF.Style.Color? = nil,
            elements: [ElementRole: ElementStyle],
            codeSyntax: CodeSyntaxTheme,
        ) {
            self.palette = palette
            self.pageBackground = pageBackground
            self.elements = elements
            self.codeSyntax = codeSyntax
        }

        /// The style of `role`: its own, else the body's, else plain regular text.
        public func style(for role: ElementRole) -> ElementStyle {
            elements[role] ?? elements[.body] ?? ElementStyle(fontRole: .regular, color: palette.foreground)
        }

        /// Dark text on the paper's white.
        public static let `default` = Theme(
            palette: .default,
            elements: Self.defaultElements(palette: .default),
            codeSyntax: .default,
        )

        /// Light text on a filled, near black page.
        public static let dark = Theme(
            palette: .dark,
            pageBackground: Palette.dark.background,
            elements: Self.darkElements(palette: .dark),
            codeSyntax: .dark,
        )

        /// Greys only, for paper.
        public static let print = Theme(
            palette: .print,
            elements: Self.printElements(palette: .print),
            codeSyntax: .print,
        )

        /// ``default``, ``dark`` and ``print``.
        public static var builtInThemes: [Theme] {
            [.default, .dark, .print]
        }
    }
}
