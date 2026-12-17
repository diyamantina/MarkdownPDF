import Foundation

/// The side a list, a quote or a footnote begins at: the left, or the right when its text runs from right to left.
extension BidiParagraphOrdering {
    /// The direction of blocks: that of the first paragraph, heading or cell in them that holds a letter with a direction, from left to
    /// right when none does.
    func direction(of blocks: [MarkdownPDF.Input.Block]) -> Direction {
        firstDirection(in: blocks) ?? .leftToRight
    }

    /// The one side of a list: that of most of its items, each asked by its own first letter. Items without such a letter do not count,
    /// and with as many on each side the first letter of the list decides. The first letter alone would send a whole English list to the
    /// right, its marks far from its text, because it begins with a Hebrew word.
    func direction(ofItems items: [MarkdownPDF.Input.Block.ListItem]) -> Direction {
        let sides = items.compactMap { firstDirection(in: $0.blocks) }
        let balance = sides.reduce(0) { $0 + ($1 == .rightToLeft ? 1 : -1) }
        if balance == 0 {
            return sides.first ?? .leftToRight
        }
        return balance > 0 ? .rightToLeft : .leftToRight
    }

    /// A loop and not a recursion: it is asked for at every level of a nested document, where the stack is already in use.
    private func firstDirection(in blocks: [MarkdownPDF.Input.Block]) -> Direction? {
        var waiting = Array(blocks.reversed())
        while let block = waiting.popLast() {
            switch block {
            case let .heading(_, content), let .paragraph(content):
                if let direction = direction(ofInlines: content) {
                    return direction
                }
            case let .blockQuote(blocks):
                waiting += blocks.reversed()
            case let .unorderedList(items), let .orderedList(_, items):
                for item in items.reversed() {
                    waiting += item.blocks.reversed()
                }
            case let .table(table):
                for cell in table.headers + table.rows.flatMap(\.self) {
                    if let direction = direction(ofInlines: cell) {
                        return direction
                    }
                }
            // Code, formulas and charts are drawn from left to right whatever is around them, so they decide nothing.
            case .codeBlock, .displayMath, .html, .thematicBreak, .pageBreak, .footnoteDefinition:
                continue
            }
        }
        return nil
    }

    private func direction(ofInlines content: [MarkdownPDF.Input.Inline]) -> Direction? {
        direction(ofText: content.map(directionText).joined())
    }

    private func direction(ofText text: String) -> Direction? {
        guard containsRightToLeftText(text) else {
            return text.unicodeScalars.contains { MarkdownPDF.Bidi.Class($0) == .leftToRight } ? .leftToRight : nil
        }
        return direction(of: text)
    }

    /// The text of an inline as the ordering of its line sees it: a formula is one object, and what stands for a note or a picture has no
    /// letter of its own.
    private func directionText(_ inline: MarkdownPDF.Input.Inline) -> String {
        switch inline {
        case let .text(text), let .code(text):
            text
        case let .emphasis(children), let .strong(children), let .strikethrough(children), let .link(children, _, _):
            children.map(directionText).joined()
        case .inlineMath, .image, .footnoteReference:
            "\u{FFFC}"
        case .softBreak, .lineBreak:
            " "
        case .indexMarker:
            ""
        }
    }
}

extension Layout {
    typealias Direction = BidiParagraphOrdering.Direction

    /// Draws the number or the bullet of an item or a note at the side it begins at. In text from right to left the full stop after a
    /// number stands at its left.
    mutating func drawLabel(_ run: PDFTextRun, direction: Direction) throws {
        guard direction == .rightToLeft else {
            try drawRuns([run], x: options.margins.left, y: y, applyBidi: false)
            return
        }
        var run = run
        run.paragraphDirection = direction
        try drawRuns([run], x: options.margins.left, y: y, maxWidth: contentWidth, direction: direction)
    }
}
