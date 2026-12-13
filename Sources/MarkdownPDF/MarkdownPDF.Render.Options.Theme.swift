import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Render.Options {
    /// A complete document theme resolved by the portable renderer.
    ///
    /// Sizes, line heights, and spacing are multipliers of ``baseFontSize``.
    /// Colors are emitted as PDF DeviceRGB values. The default theme preserves
    /// the renderer's historical output and does not draw an explicit page
    /// background, so default PDFs remain byte-stable.
    public struct Theme: Equatable, Sendable {
        public var palette: Palette
        public var pageBackground: MarkdownPDF.Style.Color?
        public var elements: [ElementRole: ElementStyle]
        public var codeSyntax: CodeSyntaxTheme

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

        public func style(for role: ElementRole) -> ElementStyle {
            elements[role] ?? elements[.body] ?? ElementStyle(fontRole: .regular, color: palette.foreground)
        }

        public static let `default` = Theme(
            palette: .default,
            elements: Self.defaultElements(palette: .default),
            codeSyntax: .default,
        )

        public static let dark = Theme(
            palette: .dark,
            pageBackground: Palette.dark.background,
            elements: Self.darkElements(palette: .dark),
            codeSyntax: .dark,
        )

        public static let print = Theme(
            palette: .print,
            elements: Self.printElements(palette: .print),
            codeSyntax: .print,
        )

        public static var builtInThemes: [Theme] {
            [.default, .dark, .print]
        }
    }
}
