import Foundation

/// Finds the notes whose text the notes section leaves out (``MarkdownPDF/Render/Report/LostNote``). It walks the documents in the order the notes are
/// collected for drawing, so the first note of a label is the one that is drawn.
enum LostNotes {
    /// The lost notes of `documents`. `isDrawn` answers for the position of a document, from 0, and the key of a label (`footnoteLabelKey`).
    static func of(_ documents: [MarkdownPDF.Input.Document], isDrawn: (Int, String) -> Bool) -> [MarkdownPDF.Render.Report.LostNote] {
        var lost: [MarkdownPDF.Render.Report.LostNote] = []
        for (index, document) in documents.enumerated() {
            var taken = Set<String>()
            for (position, note) in notes(in: document.blocks).enumerated() {
                let key = footnoteLabelKey(note.label)
                let isFirst = taken.insert(key).inserted
                if isFirst, isDrawn(index, key) {
                    continue
                }
                lost.append(MarkdownPDF.Render.Report.LostNote(
                    reason: isFirst ? .notReferenced : .labelIsTaken,
                    label: note.label,
                    source: index + 1,
                    position: position + 1,
                    opening: opening(of: note.blocks),
                ))
            }
        }
        return lost
    }

    private static func notes(in blocks: [MarkdownPDF.Input.Block]) -> [(label: String, blocks: [MarkdownPDF.Input.Block])] {
        blocks.flatMap { block -> [(label: String, blocks: [MarkdownPDF.Input.Block])] in
            switch block {
            case let .footnoteDefinition(label, blocks):
                [(label, blocks)]
            case let .blockQuote(blocks):
                notes(in: blocks)
            case let .unorderedList(items), let .orderedList(_, items):
                items.flatMap { notes(in: $0.blocks) }
            case .heading, .paragraph, .codeBlock, .displayMath, .table, .thematicBreak, .pageBreak, .html:
                []
            }
        }
    }

    /// The first eight words, with an ellipsis when there are more.
    private static func opening(of blocks: [MarkdownPDF.Input.Block]) -> String {
        let words = blocks.flatMap(\.drawnTexts).joined(separator: " ").split(whereSeparator: \.isWhitespace)
        return words.prefix(8).joined(separator: " ") + (words.count > 8 ? "…" : "")
    }
}
