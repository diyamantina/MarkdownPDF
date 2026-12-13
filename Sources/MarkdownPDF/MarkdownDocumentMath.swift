import ExtendedMarkdownCore
import Foundation

/// Whether a document holds a formula, and whether one needs symbols the base fonts do not have (an integral, an infinity, a Greek letter, a
/// relation, a sum). With the bundled faces every formula is drawn with the math face, which has the math italic of a variable; with faces of the
/// caller's own only a formula that needs a symbol is.
extension MarkdownPDF.Input.Document {
    var containsMath: Bool {
        blocks.contains { $0.containsMath { _ in true } }
    }

    var containsMathNeedingSymbols: Bool {
        blocks.contains { $0.containsMath(where: \.needsSymbolGlyphs) }
    }
}

extension MarkdownPDF.Render.Options.EmbeddedFonts {
    func hasSameTextFaces(as other: Self) -> Bool {
        regular == other.regular && bold == other.bold && italic == other.italic && monospaced == other.monospaced
    }
}

extension MarkdownPDF.Input.Math {
    /// True when the source has a character outside WinAnsi, or a command that is a symbol and not a layout word or a function name.
    var needsSymbolGlyphs: Bool {
        if source.unicodeScalars.contains(where: { !PDFTextEncoding.isRepresentable($0) }) {
            return true
        }
        var commands: [String] = []
        var current: String?
        for character in source {
            if let name = current {
                if character.isLetter {
                    current = name + String(character)
                    continue
                }
                commands.append(name)
                current = nil
            }
            if character == "\\" {
                current = ""
            }
        }
        if let name = current {
            commands.append(name)
        }
        return commands.contains { !$0.isEmpty && !Self.layoutAndFunctionCommands.contains($0) }
    }

    /// Commands that draw with ASCII letters and rules only: layout words and the names of functions.
    private static let layoutAndFunctionCommands: Set<String> = [
        "frac", "dfrac", "tfrac", "sqrt", "left", "right", "text", "mathrm", "mathbf", "mathit", "mathsf", "mathtt",
        "operatorname", "quad", "qquad", "over", "binom", "begin", "end", "limits", "nolimits", "displaystyle",
        "textstyle", "sin", "cos", "tan", "log", "ln", "exp", "lim", "max", "min", "det", "gcd", "sup", "inf",
    ]
}

private extension MarkdownPDF.Input.Block {
    /// Whether the block holds a formula that passes `test`.
    func containsMath(where test: (MarkdownPDF.Input.Math) -> Bool) -> Bool {
        switch self {
        case let .heading(_, content), let .paragraph(content):
            content.contains { $0.containsMath(where: test) }
        case let .blockQuote(blocks), let .footnoteDefinition(_, blocks):
            blocks.contains { $0.containsMath(where: test) }
        case let .unorderedList(items), let .orderedList(_, items):
            items.contains { $0.blocks.contains { $0.containsMath(where: test) } }
        case let .displayMath(math):
            test(math)
        case let .table(table):
            (table.headers + table.rows.flatMap(\.self)).contains { $0.contains { $0.containsMath(where: test) } }
        case let .codeBlock(info, code):
            // A tile is written as a fence, and the text in its box can hold formulas. Only a document parsed with math
            // typesetting asks, so the texts are read the same way.
            tileTexts(info: info, code: code).contains { text in
                ExtendedMarkdown.Core.InlineParser(options: .init(mathTypesetting: true)).parse(text)
                    .contains { $0.containsMath(where: test) }
            }
        case .html, .thematicBreak, .pageBreak:
            false
        }
    }

    private func tileTexts(info: String?, code: String) -> [String] {
        guard let type = TileBlock.fenceType(info), case let .tile(tile) = TileBlock.parse(type: type, body: code) else {
            return []
        }
        return tile.inlineMarkdownTexts
    }
}

private extension MarkdownPDF.Input.Inline {
    func containsMath(where test: (MarkdownPDF.Input.Math) -> Bool) -> Bool {
        switch self {
        case let .inlineMath(math):
            test(math)
        case let .emphasis(children), let .strong(children), let .strikethrough(children):
            children.contains { $0.containsMath(where: test) }
        case let .link(children, _, _):
            children.contains { $0.containsMath(where: test) }
        case .text, .code, .image, .softBreak, .lineBreak, .footnoteReference, .indexMarker:
            false
        }
    }
}
