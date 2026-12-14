import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// The colours of highlighted code, one for each kind of token.
    struct CodeSyntaxTheme: Equatable, Sendable {
        /// Code that is none of the kinds below.
        public var text: MarkdownPDF.Style.Color
        /// Words the language reserves.
        public var keyword: MarkdownPDF.Style.Color
        /// Names.
        public var identifier: MarkdownPDF.Style.Color
        /// Text literals.
        public var string: MarkdownPDF.Style.Color
        /// Number literals.
        public var number: MarkdownPDF.Style.Color
        /// Comments.
        public var comment: MarkdownPDF.Style.Color
        /// Operators.
        public var operatorToken: MarkdownPDF.Style.Color
        /// Brackets, commas and other punctuation.
        public var punctuation: MarkdownPDF.Style.Color
        /// What the highlighter could not read.
        public var error: MarkdownPDF.Style.Color

        /// A theme from its nine colours.
        public init(
            text: MarkdownPDF.Style.Color,
            keyword: MarkdownPDF.Style.Color,
            identifier: MarkdownPDF.Style.Color,
            string: MarkdownPDF.Style.Color,
            number: MarkdownPDF.Style.Color,
            comment: MarkdownPDF.Style.Color,
            operatorToken: MarkdownPDF.Style.Color,
            punctuation: MarkdownPDF.Style.Color,
            error: MarkdownPDF.Style.Color,
        ) {
            self.text = text
            self.keyword = keyword
            self.identifier = identifier
            self.string = string
            self.number = number
            self.comment = comment
            self.operatorToken = operatorToken
            self.punctuation = punctuation
            self.error = error
        }

        /// Colours for a white page.
        public static let `default` = CodeSyntaxTheme(
            text: .black,
            keyword: .sourceCodeKeyword,
            identifier: .black,
            string: .sourceCodeString,
            number: .sourceCodeNumber,
            comment: .sourceCodeComment,
            operatorToken: .sourceCodeOperator,
            punctuation: .sourceCodePunctuation,
            error: .black,
        )

        /// Colours from ``Palette/dark``.
        public static let dark = CodeSyntaxTheme(
            text: Palette.dark.foreground,
            keyword: Palette.dark.base0D,
            identifier: Palette.dark.foreground,
            string: Palette.dark.base0B,
            number: Palette.dark.base0E,
            comment: Palette.dark.base04,
            operatorToken: Palette.dark.base05,
            punctuation: Palette.dark.base05,
            error: Palette.dark.base08,
        )

        /// Greys from ``Palette/print``, for paper.
        public static let print = CodeSyntaxTheme(
            text: Palette.print.foreground,
            keyword: Palette.print.base0D,
            identifier: Palette.print.foreground,
            string: Palette.print.base04,
            number: Palette.print.base05,
            comment: Palette.print.base03,
            operatorToken: Palette.print.base05,
            punctuation: Palette.print.base05,
            error: Palette.print.foreground,
        )

        func color(for tokenKind: SourceCodeTokenKind) -> MarkdownPDF.Style.Color {
            switch tokenKind {
            case .text:
                text
            case .keyword:
                keyword
            case .identifier:
                identifier
            case .string:
                string
            case .number:
                number
            case .comment:
                comment
            case .operatorToken:
                operatorToken
            case .punctuation:
                punctuation
            case .error:
                error
            }
        }
    }
}
