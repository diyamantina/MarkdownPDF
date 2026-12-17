import Foundation
import MarkdownPDFCode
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
        /// What the highlighter could not read. No piece of code is this today.
        public var error: MarkdownPDF.Style.Color
        /// Names of types, and the parts of a selector.
        public var type: MarkdownPDF.Style.Color
        /// Names that are called or declared with arguments, and the names of commands.
        public var function: MarkdownPDF.Style.Color
        /// Keys, attributes of a tag, and variables of a shell.
        public var property: MarkdownPDF.Style.Color
        /// Annotations, directives and the options of a command.
        public var attribute: MarkdownPDF.Style.Color
        /// Lines a difference adds.
        public var inserted: MarkdownPDF.Style.Color
        /// Lines a difference takes away.
        public var deleted: MarkdownPDF.Style.Color

        /// A theme from its colours. A colour that is left out is that of the nearest kind: the identifier's for types, functions and properties, the
        /// keyword's for attributes, the string's for inserted and the error's for deleted lines.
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
            type: MarkdownPDF.Style.Color? = nil,
            function: MarkdownPDF.Style.Color? = nil,
            property: MarkdownPDF.Style.Color? = nil,
            attribute: MarkdownPDF.Style.Color? = nil,
            inserted: MarkdownPDF.Style.Color? = nil,
            deleted: MarkdownPDF.Style.Color? = nil,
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
            self.type = type ?? identifier
            self.function = function ?? identifier
            self.property = property ?? identifier
            self.attribute = attribute ?? keyword
            self.inserted = inserted ?? string
            self.deleted = deleted ?? error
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
            type: .sourceCodeType,
            function: .sourceCodeFunction,
            property: .sourceCodeProperty,
            attribute: .sourceCodeAttribute,
            inserted: .sourceCodeInserted,
            deleted: .sourceCodeDeleted,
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
            type: Palette.dark.base0C,
            function: Palette.dark.base0A,
            property: Palette.dark.base09,
            attribute: Palette.dark.base0F,
            inserted: Palette.dark.base0B,
            deleted: Palette.dark.base08,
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
            type: Palette.print.base05,
            function: Palette.print.foreground,
            property: Palette.print.base04,
            attribute: Palette.print.base04,
            inserted: Palette.print.foreground,
            deleted: Palette.print.base03,
        )

        func color(for kind: MarkdownPDF.Code.Kind) -> MarkdownPDF.Style.Color {
            switch kind {
            case .text:
                text
            case .keyword:
                keyword
            case .identifier:
                identifier
            case .string:
                string
            case .number, .literal:
                number
            case .comment:
                comment
            case .operatorToken:
                operatorToken
            case .punctuation:
                punctuation
            case .type:
                type
            case .function:
                function
            case .property:
                property
            case .attribute:
                attribute
            case .inserted:
                inserted
            case .deleted:
                deleted
            }
        }
    }
}
