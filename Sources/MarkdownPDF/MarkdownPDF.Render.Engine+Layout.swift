import ExtendedMarkdownCore
import Foundation
import MathTypeset

extension MarkdownPDF.Render.Engine {
    /// The decoded cover image, named `Im1`, or nil when there is no cover. Throws a
    /// typed error for a file that cannot be read and for bytes that are not a PNG or
    /// JPEG: a cover is never dropped silently.
    static func coverImage(for cover: MarkdownPDF.Render.Options.Cover) throws -> PDFImage? {
        guard let source = cover.image else {
            return nil
        }

        switch source {
        case let .data(data):
            guard let image = PDFImage.decode(data: data, name: "Im1") else {
                throw MarkdownPDF.Render.Failure.coverImageUnsupported("cover image data")
            }
            return image
        case let .file(path, baseURL):
            let data: Data
            do {
                data = try Data(contentsOf: PDFImage.resolvedURL(source: path, baseURL: baseURL))
            } catch {
                throw MarkdownPDF.Render.Failure.coverImageUnreadable(path)
            }
            guard let image = PDFImage.decode(data: data, name: "Im1") else {
                throw MarkdownPDF.Render.Failure.coverImageUnsupported(path)
            }
            return image
        }
    }
}

extension MarkdownPDF.Input.Inline {
    var isIndexMarker: Bool {
        if case .indexMarker = self {
            return true
        }
        return false
    }
}

extension MarkdownPDF.Input.Document {
    var containsNonWinAnsiText: Bool {
        blocks.contains(where: \.containsNonWinAnsiText)
    }
}

extension MarkdownPDF.Input.Block {
    var isHeading: Bool {
        if case .heading = self {
            return true
        }
        return false
    }

    /// Whether the block is a picture drawn whole: an image alone in its paragraph, or a flow tile.
    var isPicture: Bool {
        switch self {
        case let .paragraph(content):
            if content.count == 1, case .image = content[0] {
                true
            } else {
                false
            }
        case let .codeBlock(info, _):
            TileBlock.fenceType(info) == "flow"
        default:
            false
        }
    }

    /// The list cut down to its first item, or nil when the block is not a list or
    /// the list is empty.
    var firstListItemAlone: MarkdownPDF.Input.Block? {
        switch self {
        case let .unorderedList(items):
            items.first.map { .unorderedList([$0]) }
        case let .orderedList(start, items):
            items.first.map { .orderedList(start: start, items: [$0]) }
        default:
            nil
        }
    }

    var containsNonWinAnsiText: Bool {
        switch self {
        case let .heading(_, content), let .paragraph(content):
            content.contains(where: \.containsNonWinAnsiText)
        case let .blockQuote(blocks):
            blocks.contains(where: \.containsNonWinAnsiText)
        case let .unorderedList(items), let .orderedList(_, items):
            items.contains { $0.blocks.contains(where: \.containsNonWinAnsiText) }
        case let .codeBlock(_, code), let .html(code):
            code.containsNonWinAnsiScalar
        case let .displayMath(math):
            math.source.containsNonWinAnsiScalar
        case let .table(table):
            (table.headers + table.rows.flatMap(\.self))
                .contains { $0.contains(where: \.containsNonWinAnsiText) }
        case let .footnoteDefinition(_, blocks):
            blocks.contains(where: \.containsNonWinAnsiText)
        case .thematicBreak, .pageBreak:
            false
        }
    }
}

extension MarkdownPDF.Input.Inline {
    var containsNonWinAnsiText: Bool {
        switch self {
        case let .text(text), let .code(text):
            text.containsNonWinAnsiScalar
        case let .inlineMath(math):
            math.source.containsNonWinAnsiScalar
        case let .emphasis(children), let .strong(children), let .strikethrough(children):
            children.contains(where: \.containsNonWinAnsiText)
        case let .link(children, _, _):
            children.contains(where: \.containsNonWinAnsiText)
        case let .image(alt, _, _):
            alt.containsNonWinAnsiScalar
        case .softBreak, .lineBreak, .footnoteReference, .indexMarker:
            false
        }
    }
}

extension String {
    var containsNonWinAnsiScalar: Bool {
        PDFTextEncoding.strippingInvisibleFormatControls(self)
            .unicodeScalars
            .contains { !PDFTextEncoding.isRepresentable($0) }
    }
}

func footnoteLabelKey(_ label: String) -> String {
    label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
}

extension PDFTextRun {
    func withText(_ newText: String) -> PDFTextRun {
        var run = PDFTextRun(
            text: newText,
            font: font,
            size: size,
            color: color,
            underline: underline,
            strikethrough: strikethrough,
            linkDestination: linkDestination,
            baselineOffset: baselineOffset,
            namedDestination: namedDestination,
            inlineMathBox: inlineMathBox,
            isIndexable: isIndexable,
        )
        run.formula = formula
        run.picture = picture
        run.lettering = lettering
        run.paragraphDirection = paragraphDirection
        return run
    }
}

// MARK: - Board tiles

/// Drawing of the board tiles: a pill, a progress bar and a row of figure cards, in the PDF.
///
/// The colors are the hues of the page's status colors in print (blue running, gray waiting, amber blocked, green
/// done, red failed), and the word of the state is always printed, so no color is ever the only signal. Every figure
/// is drawn from the exact numbers of ``TileBlock``.
extension Layout {
    /// The tile type of a ```` ```tile TYPE ```` fence, or nil when the fence is not a tile fence.
    mutating func renderTileBlock(type: String, code: String) throws {
        switch TileBlock.parse(type: type, body: code) {
        case let .tile(tile):
            switch tile {
            case let .pill(pill): try drawPill(pill)
            case let .progress(progress): try drawProgress(progress)
            case let .kpi(cards): try drawKPI(cards)
            case let .timeline(timeline): try drawTimeline(timeline)
            case let .flow(flow): try drawFlow(flow)
            case let .callout(callout): try drawCallout(callout)
            case let .cta(cta): try drawCTA(cta)
            case let .hero(hero): try drawHero(hero)
            case let .cards(cards): try drawCards(cards)
            }
        case let .unsupported(reason):
            try renderCodeBlock("Unsupported tile: \(reason)\n\(code)")
        }
    }

    private static func tileFill(_ status: TileBlock.Status) -> MarkdownPDF.Style.Color {
        switch status {
        case .running: MarkdownPDF.Style.Color(red: 0.86, green: 0.92, blue: 1.0)
        case .waiting: MarkdownPDF.Style.Color(red: 0.93, green: 0.94, blue: 0.95)
        case .blocked: MarkdownPDF.Style.Color(red: 1.0, green: 0.93, blue: 0.78)
        case .done: MarkdownPDF.Style.Color(red: 0.86, green: 0.96, blue: 0.88)
        case .failed: MarkdownPDF.Style.Color(red: 1.0, green: 0.88, blue: 0.88)
        }
    }

    private static func tileInk(_ status: TileBlock.Status) -> MarkdownPDF.Style.Color {
        switch status {
        case .running: MarkdownPDF.Style.Color(red: 0.11, green: 0.26, blue: 0.73)
        case .waiting: MarkdownPDF.Style.Color(red: 0.33, green: 0.37, blue: 0.42)
        case .blocked: MarkdownPDF.Style.Color(red: 0.57, green: 0.31, blue: 0.04)
        case .done: MarkdownPDF.Style.Color(red: 0.08, green: 0.46, blue: 0.21)
        case .failed: MarkdownPDF.Style.Color(red: 0.69, green: 0.13, blue: 0.13)
        }
    }

    private static func toneColor(_ tone: TileBlock.Tone) -> MarkdownPDF.Style.Color {
        switch tone {
        case .good: MarkdownPDF.Style.Color(red: 0.08, green: 0.46, blue: 0.21)
        case .bad: MarkdownPDF.Style.Color(red: 0.69, green: 0.13, blue: 0.13)
        case .neutral: MarkdownPDF.Style.Color(red: 0.33, green: 0.37, blue: 0.42)
        }
    }

    private static let tileRule = MarkdownPDF.Style.Color(red: 0.8, green: 0.82, blue: 0.85)
    private static let tileMuted = MarkdownPDF.Style.Color(red: 0.35, green: 0.38, blue: 0.43)

    private func tileRun(_ text: String, bold: Bool = false, size: Double, color: MarkdownPDF.Style.Color) -> PDFTextRun {
        PDFTextRun(text: text, font: standardFont(for: bold ? .bold : .regular), size: size, color: color)
    }

    // MARK: pill

    private mutating func drawPill(_ pill: TileBlock.Pill) throws {
        let size = fontSize(for: .paragraph)
        let padding = 5.0
        let height = size + 2 * padding
        let label = pill.label.map { tileRun($0 + "  ", size: size, color: .black) }
        let word = tileRun(pill.status.rawValue, bold: true, size: size, color: Self.tileInk(pill.status))
        // the label's trailing spaces are part of its advance here: they are the gap to the state word
        let labelWidth = try label.map { try textWidth([$0]) } ?? 0
        let wordWidth = try inkWidth(ofLine: [word])
        let width = min(contentWidth, labelWidth + wordWidth + 4 * padding)
        ensureSpace(height)
        markBlockQuoteContentDrawn()
        let left = options.margins.left
        asDecoration { renderer in
            renderer.currentPage.drawRectangle(
                x: left, y: renderer.y - height, width: width, height: height,
                stroke: Self.tileInk(pill.status), fill: Self.tileFill(pill.status),
            )
        }
        let baseline = y - padding - size * 0.8
        try inElement(.paragraph) { renderer in
            var x = left + padding * 2
            if let label {
                try renderer.drawRuns([label], x: x, y: baseline)
                x += labelWidth
            }
            try renderer.drawRuns([word], x: x, y: baseline)
        }
        y -= height + figureTrailingSpacing
    }

    // MARK: progress

    private mutating func drawProgress(_ progress: TileBlock.Progress) throws {
        let size = fontSize(for: .paragraph)
        let barHeight = 8.0
        let textHeight = size * 1.4
        let height = textHeight + 4 + barHeight
        ensureSpace(height)
        let name = progress.label ?? options.wordsToWrite.progress
        let count = progress.count(in: options.wordsToWrite)
        let figure = beginStructureElement(
            .figure, attributes: PDFTaggedContent.Attributes(alternateDescription: "\(name): \(count)"),
        )
        let marked = beginMarkedContentForCurrentElement()
        markBlockQuoteContentDrawn()
        let left = options.margins.left
        let baseline = y - size
        var x = left
        if let label = progress.label {
            let labelRun = tileRun(label + " ", size: size, color: .black)
            try drawRuns([labelRun], x: x, y: baseline)
            x += try inkWidth(ofLine: [labelRun]) + size * 0.3
        }
        try drawRuns([tileRun(count, bold: true, size: size, color: .black)], x: x, y: baseline)
        let trackTop = y - textHeight - 4
        currentPage.drawRectangle(
            x: left, y: trackTop - barHeight, width: contentWidth, height: barHeight,
            stroke: Self.tileRule, fill: MarkdownPDF.Style.Color(red: 0.93, green: 0.94, blue: 0.96),
        )
        let fillWidth = contentWidth * Double(progress.hundredths) / 10000
        if fillWidth > 0 {
            currentPage.drawRectangle(
                x: left, y: trackTop - barHeight, width: fillWidth, height: barHeight,
                stroke: nil, fill: Self.tileInk(progress.status),
            )
        }
        endMarkedContentIfNeeded(marked)
        endStructureElement(figure)
        y -= height + figureTrailingSpacing
    }

    // MARK: timeline

    /// Dated events down a rail: a dot on the rail at each event, the date (and time) small above the title, then the body.
    /// An event is kept in one piece on a page; the rail is drawn for the length of each event and the gap after it.
    private mutating func drawTimeline(_ timeline: TileBlock.Timeline) throws {
        let size = fontSize(for: .paragraph)
        let railX = options.margins.left + 5
        let textX = options.margins.left + 20
        let textWidth = contentWidth - 20
        let gap = size * 0.9
        let accent = MarkdownPDF.Style.Color(red: 0.11, green: 0.26, blue: 0.73)
        let list = beginStructureElement(.list)
        defer { endStructureElement(list) }
        for (index, event) in timeline.events.enumerated() {
            let stamp = event.time.map { event.date + " " + $0 } ?? event.date
            let titleLines = try wrappedLines([tileRun(event.title, bold: true, size: size, color: .black)], maxWidth: textWidth)
            let bodyLines = try event.body.map {
                try wrappedLines([tileRun($0, size: size, color: .black)], maxWidth: textWidth)
            } ?? []
            let lineHeight = size * 1.35
            let height = lineHeight * Double(1 + titleLines.count + bodyLines.count)
            ensureSpace(height)
            markBlockQuoteContentDrawn()
            let isLast = index == timeline.events.count - 1
            let railBottom = y - height - (isLast ? 0 : gap)
            let railTop = index == 0 ? y - lineHeight * 0.6 : y + gap
            var baseline = y - size * 0.8
            asDecoration { renderer in
                renderer.currentPage.drawLine(x1: railX, y1: railTop, x2: railX, y2: railBottom, width: 1.2, color: Self.tileRule)
                renderer.currentPage.drawCircle(x: railX, y: baseline + size * 0.3, radius: 3.2, stroke: nil, fill: accent)
            }
            try inElement(.listItem) { renderer in
                try renderer.inElement(.listBody) { renderer in
                    try renderer.inElement(.paragraph) { renderer in
                        try renderer.drawRuns([renderer.tileRun(stamp, size: size * 0.85, color: Self.tileMuted)], x: textX, y: baseline)
                    }
                    for lines in [titleLines, bodyLines] where !lines.isEmpty {
                        try renderer.inElement(.paragraph) { renderer in
                            for line in lines {
                                baseline -= lineHeight
                                try renderer.drawRuns(line, x: textX, y: baseline)
                            }
                        }
                    }
                }
            }
            y -= height + (isLast ? figureTrailingSpacing : gap)
        }
    }

    // MARK: callout, cta, hero, cards

    private static let tileAccent = MarkdownPDF.Style.Color(red: 0.11, green: 0.26, blue: 0.73)

    /// Inline Markdown as wrapped lines of runs: emphasis, code and links are kept, a link run carries its destination.
    private func panelLines(
        _ markdown: String,
        bold: Bool = false,
        size: Double,
        color: MarkdownPDF.Style.Color = .black,
        width: Double,
    ) throws -> [[PDFTextRun]] {
        let font = standardFont(for: bold ? .bold : .regular)
        let parser = ExtendedMarkdown.Core.InlineParser(options: .init(mathTypesetting: options.mathTypesetting.isEnabled))
        let runs = try flatten(parser.parse(markdown), font: font, size: size, color: color)
        return try wrappedLines(runs, maxWidth: width)
    }

    /// Draws inside a structure element of its own. The text drawn there is tagged as that element's content.
    private mutating func inElement<Result>(
        _ role: PDFTaggedContent.Role,
        _ draw: (inout Self) throws -> Result,
    ) rethrows -> Result {
        let element = beginStructureElement(role)
        defer { endStructureElement(element) }
        return try draw(&self)
    }

    /// Draws what carries no words (a box, a rail, an arrow) as an artifact of a tagged document.
    private mutating func asDecoration(_ draw: (inout Self) -> Void) {
        let artifact = beginArtifactIfTagged()
        defer { endMarkedContentIfNeeded(artifact) }
        draw(&self)
    }

    /// Draws the lines from `top`, one below the other, as one paragraph, and returns the baseline of the last one.
    private mutating func drawPanelLines(_ lines: [[PDFTextRun]], x: Double, top: Double, lineHeight: Double) throws -> Double {
        guard !lines.isEmpty else {
            return top
        }
        return try inElement(.paragraph) { renderer in
            var baseline = top
            for line in lines {
                baseline -= lineHeight
                try renderer.drawRuns(line, x: x, y: baseline + lineHeight * 0.22)
            }
            return baseline
        }
    }

    private mutating func drawCallout(_ callout: TileBlock.Callout) throws {
        let size = fontSize(for: .paragraph)
        let padding = 10.0
        let lineHeight = size * 1.35
        let inner = contentWidth - 2 * padding - 4
        let title = try panelLines(callout.title ?? options.wordsToWrite.note, bold: true, size: size, width: inner)
        let body = try callout.body.map { try panelLines($0, size: size, width: inner) } ?? []
        let height = 2 * padding + lineHeight * Double(title.count + body.count)
        ensureSpace(height)
        markBlockQuoteContentDrawn()
        let left = options.margins.left
        asDecoration { renderer in
            renderer.currentPage.drawRectangle(
                x: left, y: renderer.y - height, width: renderer.contentWidth, height: height,
                stroke: Self.tileRule, fill: MarkdownPDF.Style.Color(red: 0.94, green: 0.96, blue: 1.0),
            )
            renderer.currentPage.drawRectangle(x: left, y: renderer.y - height, width: 3.5, height: height, stroke: nil, fill: Self.tileAccent)
        }
        let cursor = try drawPanelLines(title, x: left + padding + 4, top: y - padding, lineHeight: lineHeight)
        _ = try drawPanelLines(body, x: left + padding + 4, top: cursor, lineHeight: lineHeight)
        y -= height + figureTrailingSpacing
    }

    /// A row of buttons: the label is a link, the first button is filled and the others outlined. Returns the height of the row.
    private mutating func drawButtons(_ buttons: [TileBlock.Button], x: Double, top: Double, size: Double) throws -> Double {
        let height = size + 10
        var cursor = x
        for (index, button) in buttons.enumerated() {
            let fill = index == 0
            let label = PDFTextRun(
                text: button.label, font: standardFont(for: .bold), size: size,
                color: fill ? .white : Self.tileAccent, linkDestination: button.destination,
            )
            let width = try inkWidth(ofLine: [label]) + 20
            asDecoration { renderer in
                renderer.currentPage.drawRoundedRectangle(
                    x: cursor, y: top - height, width: width, height: height, radius: 5,
                    stroke: Self.tileAccent, fill: fill ? Self.tileAccent : .white, lineWidth: 1,
                )
            }
            try inElement(.paragraph) { renderer in
                try renderer.drawRuns([label], x: cursor + 10, y: top - height + 5 + size * 0.2)
            }
            cursor += width + 8
        }
        return height
    }

    private mutating func drawCTA(_ cta: TileBlock.CTA) throws {
        let size = fontSize(for: .paragraph)
        let padding = 12.0
        let lineHeight = size * 1.35
        let inner = contentWidth - 2 * padding
        let title = try panelLines(cta.title, bold: true, size: size * 1.2, width: inner)
        let body = try cta.body.map { try panelLines($0, size: size, width: inner) } ?? []
        let buttonsHeight = cta.buttons.isEmpty ? 0 : size + 10 + 8
        let height = 2 * padding + lineHeight * 1.2 * Double(title.count) + lineHeight * Double(body.count) + buttonsHeight
        ensureSpace(height)
        markBlockQuoteContentDrawn()
        let left = options.margins.left
        asDecoration { renderer in
            renderer.currentPage.drawRoundedRectangle(
                x: left, y: renderer.y - height, width: renderer.contentWidth, height: height, radius: 8,
                stroke: Self.tileRule, fill: MarkdownPDF.Style.Color(red: 0.97, green: 0.98, blue: 0.99), lineWidth: 1,
            )
        }
        var cursor = try drawPanelLines(title, x: left + padding, top: y - padding, lineHeight: lineHeight * 1.2)
        cursor = try drawPanelLines(body, x: left + padding, top: cursor, lineHeight: lineHeight)
        if !cta.buttons.isEmpty {
            _ = try drawButtons(cta.buttons, x: left + padding, top: cursor - 8, size: size)
        }
        y -= height + figureTrailingSpacing
    }

    private mutating func drawHero(_ hero: TileBlock.Hero) throws {
        let size = fontSize(for: .paragraph)
        let lineHeight = size * 1.35
        let eyebrow = try hero.eyebrow.map { try panelLines($0, size: size * 0.85, color: Self.tileMuted, width: contentWidth) } ?? []
        let title = try hero.title.map { try panelLines($0, bold: true, size: size * 1.9, width: contentWidth) } ?? []
        let body = try hero.body.map { try panelLines($0, size: size * 1.1, width: contentWidth) } ?? []
        let buttonsHeight = hero.buttons.isEmpty ? 0 : size + 10 + 10
        let height = lineHeight * 0.9 * Double(eyebrow.count) + lineHeight * 2.2 * Double(title.count)
            + lineHeight * 1.15 * Double(body.count) + buttonsHeight + 6
        ensureSpace(height)
        markBlockQuoteContentDrawn()
        let left = options.margins.left
        var cursor = try drawPanelLines(eyebrow, x: left, top: y, lineHeight: lineHeight * 0.9)
        cursor = try drawPanelLines(title, x: left, top: cursor - 2, lineHeight: lineHeight * 2.2)
        cursor = try drawPanelLines(body, x: left, top: cursor - 2, lineHeight: lineHeight * 1.15)
        if !hero.buttons.isEmpty {
            _ = try drawButtons(hero.buttons, x: left, top: cursor - 10, size: size)
        }
        y -= height + figureTrailingSpacing
    }

    private mutating func drawCards(_ grid: TileBlock.Cards) throws {
        let size = fontSize(for: .paragraph)
        let gap = 10.0
        let padding = 10.0
        let lineHeight = size * 1.3
        let columns = Double(grid.columns)
        let width = (contentWidth - gap * (columns - 1)) / columns
        let inner = width - 2 * padding
        let rows = stride(from: 0, to: grid.cards.count, by: grid.columns).map {
            Array(grid.cards[$0 ..< min($0 + grid.columns, grid.cards.count)])
        }
        let list = beginStructureElement(.list)
        defer { endStructureElement(list) }
        for row in rows {
            struct Prepared {
                var badge: [[PDFTextRun]]
                var title: [[PDFTextRun]]
                var body: [[PDFTextRun]]
            }
            var prepared: [Prepared] = []
            for card in row {
                let titleRuns = try panelLines(card.title, bold: true, size: size * 1.05, color: card.link == nil ? .black : Self.tileAccent, width: inner)
                    .map { line in card.link.map { destination in line.map { var run = $0
                        run.linkDestination = destination
                        return run
                    } } ?? line }
                try prepared.append(Prepared(
                    badge: card.badge.map { try panelLines($0, size: size * 0.8, color: Self.tileMuted, width: inner) } ?? [],
                    title: titleRuns,
                    body: card.body.map { try panelLines($0, size: size, width: inner) } ?? [],
                ))
            }
            let lines = prepared.map { $0.badge.count + $0.title.count + $0.body.count }.max() ?? 1
            let height = 2 * padding + lineHeight * Double(lines)
            ensureSpace(height)
            markBlockQuoteContentDrawn()
            for (index, item) in prepared.enumerated() {
                let left = options.margins.left + Double(index) * (width + gap)
                asDecoration { renderer in
                    renderer.currentPage.drawRoundedRectangle(
                        x: left, y: renderer.y - height, width: width, height: height, radius: 6,
                        stroke: Self.tileRule, fill: MarkdownPDF.Style.Color(red: 0.99, green: 0.99, blue: 1.0), lineWidth: 1,
                    )
                }
                try inElement(.listItem) { renderer in
                    try renderer.inElement(.listBody) { renderer in
                        var cursor = try renderer.drawPanelLines(item.badge, x: left + padding, top: renderer.y - padding, lineHeight: lineHeight)
                        cursor = try renderer.drawPanelLines(item.title, x: left + padding, top: cursor, lineHeight: lineHeight)
                        _ = try renderer.drawPanelLines(item.body, x: left + padding, top: cursor, lineHeight: lineHeight)
                    }
                }
            }
            y -= height + gap
        }
        y += gap - figureTrailingSpacing - 4
    }

    // MARK: flow

    /// A dependency graph: rounded boxes in columns (in rows when it runs down), outlined and tinted by their state, joined by curved arrows, with the
    /// title above when one is written. The units of the layout are the page's (the SAME closed form as the SVG), scaled by one factor so a wide
    /// picture fits the measure. A graph that runs down also fits the height of a page, and stays on the page of its title.
    private mutating func drawFlow(_ flow: TileBlock.Flow) throws {
        let size = fontSize(for: .paragraph)
        let layout = flow.layout
        typealias Units = TileBlock.Flow.Layout
        let runsDown = flow.direction == .down
        let titleHeight = flow.title == nil ? 0 : size * 1.8
        // The whole picture is on one page: it is scaled to the width and, with its title, to the height.
        let widthScale = min(1.0, contentWidth / Double(layout.width))
        let scale = min(widthScale, (min(contentHeight, roomUnderTopHeading ?? contentHeight) - titleHeight) / Double(layout.height))
        let height = Double(layout.height) * scale
        ensureSpace(titleHeight + height)
        if let title = flow.title {
            ensureSpace(size * 2.4)
            try drawRuns([tileRun(title, bold: true, size: size, color: .black)], x: options.margins.left, y: y - size)
            y -= titleHeight
        }
        ensureSpace(height)
        let arrow = WordPattern(options.wordsToWrite.flowArrow)
        let alternative = flow.edges
            .map { arrow.filled(["from": flow.nodes[$0.source].shown, "to": flow.nodes[$0.target].shown]) }
            .joined(separator: "; ")
        let figure = beginStructureElement(
            .figure,
            attributes: PDFTaggedContent.Attributes(alternateDescription: alternative.isEmpty ? flow.title ?? options.wordsToWrite.flow : alternative),
        )
        let marked = beginMarkedContentForCurrentElement()
        markBlockQuoteContentDrawn()
        // running down, the picture is centred in the measure, as the page centres it
        let spare = runsDown ? contentWidth - Double(layout.width) * scale : 0
        let left = options.margins.left + spare / 2
        let top = y
        func px(_ units: Int) -> Double {
            left + Double(units) * scale
        }
        func py(_ units: Int) -> Double {
            top - Double(units) * scale
        }
        let edgeColor = MarkdownPDF.Style.Color(red: 0.55, green: 0.58, blue: 0.63)
        for edge in flow.edges {
            // from the right side of the source to the left side of the target, or from its bottom to the target's top
            let start: (x: Int, y: Int)
            let end: (x: Int, y: Int)
            let controls: ((x: Int, y: Int), (x: Int, y: Int))
            let wings: ((x: Int, y: Int), (x: Int, y: Int))
            if runsDown {
                start = (layout.left(ofNode: edge.source) + layout.boxWidth / 2, layout.top(ofNode: edge.source) + layout.boxHeight)
                end = (layout.left(ofNode: edge.target) + layout.boxWidth / 2, layout.top(ofNode: edge.target))
                let middle = (start.y + end.y) / 2
                controls = ((start.x, middle), (end.x, middle))
                wings = ((end.x - 4, end.y - 8), (end.x + 4, end.y - 8))
            } else {
                start = (layout.left(ofNode: edge.source) + layout.boxWidth, layout.top(ofNode: edge.source) + layout.boxHeight / 2)
                end = (layout.left(ofNode: edge.target), layout.top(ofNode: edge.target) + layout.boxHeight / 2)
                let middle = (start.x + end.x) / 2
                controls = ((middle, start.y), (middle, end.y))
                wings = ((end.x - 8, end.y - 4), (end.x - 8, end.y + 4))
            }
            currentPage.drawCurve(
                from: .init(x: px(start.x), y: py(start.y)), control1: .init(x: px(controls.0.x), y: py(controls.0.y)),
                control2: .init(x: px(controls.1.x), y: py(controls.1.y)), to: .init(x: px(end.x), y: py(end.y)),
                width: max(0.6, 1.4 * scale), color: edgeColor,
            )
            let head = [
                PDFPageCanvas.Point(x: px(wings.0.x), y: py(wings.0.y)),
                PDFPageCanvas.Point(x: px(end.x), y: py(end.y)),
                PDFPageCanvas.Point(x: px(wings.1.x), y: py(wings.1.y)),
            ]
            currentPage.drawPolygon(points: head, stroke: nil, fill: edgeColor)
        }
        for (index, node) in flow.nodes.enumerated() {
            let boxLeft = layout.left(ofNode: index)
            let boxTop = layout.top(ofNode: index)
            let status = node.status
            let stroke = status.map { Self.tileInk($0) } ?? MarkdownPDF.Style.Color(red: 0.62, green: 0.66, blue: 0.72)
            let fill = status.map { Self.tileFill($0) } ?? MarkdownPDF.Style.Color(red: 0.98, green: 0.98, blue: 0.99)
            let boxHeight = Double(layout.boxHeight) * scale
            currentPage.drawRoundedRectangle(
                x: px(boxLeft), y: py(boxTop) - boxHeight, width: Double(layout.boxWidth) * scale, height: boxHeight,
                radius: Double(Units.radius) * scale, stroke: stroke, fill: fill, lineWidth: max(0.6, 1.2 * scale),
            )
            // the text is centred, as large as fits the box up to a limit; running down, or shrunk to the height of the
            // page, it only shrinks with the picture
            let available = Double(layout.boxWidth - 12) * scale
            let probe = tileRun(node.shown, bold: true, size: 10, color: .black)
            let natural = try inkWidth(ofLine: [probe])
            let fitting = 10 * available / max(natural, 1)
            let textSize = runsDown || scale < widthScale ? min(13 * scale, fitting) : max(5, min(10 * max(scale, 0.8), fitting))
            let run = tileRun(node.shown, bold: true, size: textSize, color: status.map { Self.tileInk($0) } ?? .black)
            let textWidth = try inkWidth(ofLine: [run])
            let centerX = px(boxLeft) + Double(layout.boxWidth) * scale / 2
            let centerY = py(boxTop) - boxHeight / 2
            try drawRuns([run], x: centerX - textWidth / 2, y: centerY - textSize * 0.3)
        }
        endMarkedContentIfNeeded(marked)
        endStructureElement(figure)
        y -= height + figureTrailingSpacing
    }

    // MARK: kpi

    private mutating func drawKPI(_ cards: [TileBlock.KPICard]) throws {
        let size = fontSize(for: .paragraph)
        let gap = 8.0
        let padding = 8.0
        let minimumWidth = 120.0
        let perRow = max(1, min(cards.count, Int((contentWidth + gap) / (minimumWidth + gap))))
        let cardWidth = (contentWidth - gap * Double(perRow - 1)) / Double(perRow)
        let cardHeight = padding * 2 + size * 0.9 + size * 2.0 + size * 1.2 + size * 1.0
        let rows = stride(from: 0, to: cards.count, by: perRow).map {
            Array(cards[$0 ..< min($0 + perRow, cards.count)])
        }
        let list = beginStructureElement(.list)
        defer { endStructureElement(list) }
        for row in rows {
            ensureSpace(cardHeight)
            markBlockQuoteContentDrawn()
            for (index, card) in row.enumerated() {
                try inElement(.listItem) { renderer in
                    try renderer.inElement(.listBody) { renderer in
                        try renderer.drawCard(
                            card, x: renderer.options.margins.left + Double(index) * (cardWidth + gap),
                            width: cardWidth, height: cardHeight, size: size, padding: padding,
                        )
                    }
                }
            }
            y -= cardHeight + gap
        }
        // each row was followed by a gap; the last one is followed by the spacing of a figure instead
        y += gap - figureTrailingSpacing - 4
    }

    private mutating func drawCard(
        _ card: TileBlock.KPICard,
        x: Double,
        width: Double,
        height: Double,
        size: Double,
        padding: Double,
    ) throws {
        asDecoration { renderer in
            renderer.currentPage.drawRectangle(
                x: x, y: renderer.y - height, width: width, height: height,
                stroke: Self.tileRule, fill: MarkdownPDF.Style.Color(red: 0.97, green: 0.98, blue: 0.99),
            )
        }
        let inner = width - 2 * padding
        var baseline = y - padding - size * 0.75
        try inElement(.paragraph) { renderer in
            try renderer.drawRuns(
                [renderer.tileRun(card.label, size: size * 0.8, color: Self.tileMuted)], x: x + padding, y: baseline, maxWidth: inner,
            )
        }
        baseline -= size * 1.8
        try inElement(.paragraph) { renderer in
            try renderer.drawRuns(
                [renderer.tileRun(card.value, bold: true, size: size * 1.6, color: .black)], x: x + padding, y: baseline, maxWidth: inner,
            )
        }
        baseline -= size * 1.2
        if let change = card.change {
            let tone = Self.toneColor(change.tone)
            asDecoration { renderer in
                renderer.drawArrow(change.trend, x: x + padding, baseline: baseline, size: size * 0.8, color: tone)
            }
            let text = "\(change.trend.rawValue) \(change.delta)"
            try inElement(.paragraph) { renderer in
                try renderer.drawRuns(
                    [renderer.tileRun(text, size: size * 0.8, color: tone)],
                    x: x + padding + size * 1.1, y: baseline, maxWidth: inner - size * 1.1,
                )
            }
        }
        if let note = card.note {
            baseline -= size * 1.0
            try inElement(.paragraph) { renderer in
                try renderer.drawRuns(
                    [renderer.tileRun(note, size: size * 0.7, color: Self.tileMuted)], x: x + padding, y: baseline, maxWidth: inner,
                )
            }
        }
    }

    /// The arrow of a change, drawn as a small triangle (up, down) or a bar (flat), so it needs no glyph of any font.
    private func drawArrow(_ trend: TileBlock.Trend, x: Double, baseline: Double, size: Double, color: MarkdownPDF.Style.Color) {
        let half = size * 0.45
        let midY = baseline + size * 0.3
        typealias Point = PDFPageCanvas.Point
        switch trend {
        case .up:
            let points = [
                Point(x: x, y: midY - half), Point(x: x + 2 * half, y: midY - half), Point(x: x + half, y: midY + half),
            ]
            currentPage.drawPolygon(points: points, stroke: nil, fill: color)
        case .down:
            let points = [
                Point(x: x, y: midY + half), Point(x: x + 2 * half, y: midY + half), Point(x: x + half, y: midY - half),
            ]
            currentPage.drawPolygon(points: points, stroke: nil, fill: color)
        case .flat:
            currentPage.drawRectangle(
                x: x, y: midY - half * 0.4, width: 2 * half, height: half * 0.8, stroke: nil, fill: color,
            )
        }
    }
}
