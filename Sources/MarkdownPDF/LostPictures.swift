import Foundation

/// Finds the pictures that are printed as their words (``MarkdownPDF/Render/Report/LostPicture``). It asks what the drawing asks: whether the file can be
/// drawn, of the cache the drawing takes it from, so no file is read twice.
struct LostPictures {
    private let images: PDFImageCache
    private let supply: ImageSupply
    private let source: Int
    private var position = 0
    private var lost: [MarkdownPDF.Render.Report.LostPicture] = []

    /// Where a block stands, as far as its pictures are concerned.
    private enum Place {
        case text
        /// The blocks of a note. Their own words are set as text is.
        case note
        /// What a quotation, a list or a table of a note holds. Only its words are set.
        case wordsOfNote
    }

    /// The lost pictures of `blocks`, the content of the source at the position `source`, from 1.
    static func of(_ blocks: [MarkdownPDF.Input.Block], source: Int, supply: ImageSupply, images: PDFImageCache) throws -> [MarkdownPDF.Render.Report.LostPicture] {
        var finder = LostPictures(images: images, supply: supply, source: source)
        try finder.read(blocks, in: .text)
        return finder.lost
    }

    private mutating func read(_ blocks: [MarkdownPDF.Input.Block], in place: Place) throws {
        let inner = place == .text ? Place.text : .wordsOfNote
        for block in blocks {
            // each block can hold a picture to decode
            try Task.checkCancellation()
            switch block {
            case let .paragraph(content), let .heading(_, content):
                read(content, in: place)
            case let .blockQuote(blocks):
                try read(blocks, in: inner)
            case let .footnoteDefinition(_, blocks):
                try read(blocks, in: place == .text ? .note : inner)
            case let .unorderedList(items), let .orderedList(_, items):
                try items.forEach { try read($0.blocks, in: inner) }
            case let .table(table):
                (table.headers + table.rows.flatMap(\.self)).forEach { read($0, in: inner) }
            case .codeBlock, .displayMath, .thematicBreak, .pageBreak, .html:
                break
            }
        }
    }

    private mutating func read(_ content: [MarkdownPDF.Input.Inline], in place: Place) {
        for inline in content {
            switch inline {
            case let .image(words, address, _):
                position += 1
                if let reason = place == .wordsOfNote ? .withinNote : reason(of: address) {
                    lost.append(.init(reason: reason, words: words, address: address, source: source, position: position))
                }
            case let .emphasis(children), let .strong(children), let .strikethrough(children), let .link(children, _, _):
                read(children, in: place)
            case .text, .code, .inlineMath, .softBreak, .lineBreak, .footnoteReference, .indexMarker:
                break
            }
        }
    }

    private func reason(of address: String) -> MarkdownPDF.Render.Report.LostPicture.Reason? {
        if supply.leavesOnTheWeb(address) {
            return .remote
        }
        do {
            _ = try images.image(source: address, from: supply)
            return nil
        } catch MarkdownPDF.Render.Failure.unreadableImage {
            return .unreadable
        } catch {
            return .unsupported
        }
    }
}
