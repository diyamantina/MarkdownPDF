import Foundation

/// Finds the pictures that are printed as their words (``MarkdownPDF/Render/Report/LostPicture``). It asks what the drawing asks: whether the picture is
/// alone in its paragraph (``StandaloneImage``), and whether its file can be drawn, of the cache the drawing takes it from, so no file is read twice.
struct LostPictures {
    private let images: PDFImageCache
    private let supply: ImageSupply
    private let source: Int
    private var position = 0
    /// A note is set as running text, whatever it holds, so no picture is drawn in one.
    private var isInNote = false
    private var lost: [MarkdownPDF.Render.Report.LostPicture] = []

    /// The lost pictures of `blocks`, the content of the source at the position `source`, from 1.
    static func of(_ blocks: [MarkdownPDF.Input.Block], source: Int, supply: ImageSupply, images: PDFImageCache) -> [MarkdownPDF.Render.Report.LostPicture] {
        var finder = LostPictures(images: images, supply: supply, source: source)
        finder.read(blocks)
        return finder.lost
    }

    private mutating func read(_ blocks: [MarkdownPDF.Input.Block]) {
        for block in blocks {
            switch block {
            case let .paragraph(content):
                if !isInNote, let picture = StandaloneImage(content) {
                    meet(picture.alt, picture.source, reason: reason(for: picture))
                } else {
                    read(content)
                }
            case let .heading(_, content):
                read(content)
            case let .blockQuote(blocks):
                read(blocks)
            case let .footnoteDefinition(_, blocks):
                let before = isInNote
                isInNote = true
                read(blocks)
                isInNote = before
            case let .unorderedList(items), let .orderedList(_, items):
                items.forEach { read($0.blocks) }
            case let .table(table):
                (table.headers + table.rows.flatMap(\.self)).forEach { read($0) }
            case .codeBlock, .displayMath, .thematicBreak, .pageBreak, .html:
                break
            }
        }
    }

    private mutating func read(_ content: [MarkdownPDF.Input.Inline]) {
        for inline in content {
            switch inline {
            case let .image(alt, source, _):
                meet(alt, source, reason: .withinText)
            case let .emphasis(children), let .strong(children), let .strikethrough(children), let .link(children, _, _):
                read(children)
            case .text, .code, .inlineMath, .softBreak, .lineBreak, .footnoteReference, .indexMarker:
                break
            }
        }
    }

    private mutating func meet(_ words: String, _ address: String, reason: MarkdownPDF.Render.Report.LostPicture.Reason?) {
        position += 1
        if let reason {
            lost.append(.init(reason: reason, words: words, address: address, source: source, position: position))
        }
    }

    private func reason(for picture: StandaloneImage) -> MarkdownPDF.Render.Report.LostPicture.Reason? {
        if supply.leavesOnTheWeb(picture) {
            return .remote
        }
        do {
            _ = try images.image(source: picture.source, from: supply)
            return nil
        } catch MarkdownPDF.Render.Failure.unreadableImage {
            return .unreadable
        } catch {
            return .unsupported
        }
    }
}
