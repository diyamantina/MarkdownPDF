import Foundation
import MathTypeset

final class PDFPageCanvas {
    struct Point: Equatable {
        var x: Double
        var y: Double
    }

    private var contentStream = PDFContentStream()
    private(set) var linkAnnotations: [PDFLinkAnnotation] = []

    /// Replaces the annotations from `first` on, which belong to one link on one line, by a single annotation over their union
    /// (ISO 32000-1, 14.8.4.4.2: a `Link` element holds one object reference). Returns the index of that annotation, or nil when
    /// there is none. The target is the first annotation's; the runs of one link share it.
    @discardableResult
    func mergeLinkAnnotations(from first: Int) -> Int? {
        guard first < linkAnnotations.count else {
            return nil
        }
        var merged = linkAnnotations[first]
        for annotation in linkAnnotations[(first + 1)...] {
            let minX = min(merged.x, annotation.x)
            let minY = min(merged.y, annotation.y)
            let maxX = max(merged.x + merged.width, annotation.x + annotation.width)
            let maxY = max(merged.y + merged.height, annotation.y + annotation.height)
            merged.x = minX
            merged.y = minY
            merged.width = maxX - minX
            merged.height = maxY - minY
        }
        linkAnnotations.removeSubrange(first...)
        linkAnnotations.append(merged)
        return first
    }

    /// Adds a link over an area with no text of its own, such as a picture. Returns its index in the list of the page.
    func addLink(_ annotation: PDFLinkAnnotation) -> Int {
        linkAnnotations.append(annotation)
        return linkAnnotations.count - 1
    }

    /// Adds the link of a run that is drawn as a formula box, when it has one. The area is that of a text of the same size, made higher and
    /// deeper where the box is: a fraction can be pressed from its numerator to its denominator.
    func addLink(for run: PDFTextRun, width: Double, height: Double, depth: Double, x: Double, baselineY: Double) {
        guard let destination = run.linkDestination, !destination.isEmpty, width > 0 else {
            return
        }
        let below = max(depth, run.size * 0.25)
        let above = max(height, run.size * 0.9)
        linkAnnotations.append(
            PDFLinkAnnotation(x: x, y: baselineY - below, width: width, height: above + below, destination: destination),
        )
    }

    /// Adds the active area of the annotation at `line`, the last one, to the annotation at `index`, an earlier line of the same link,
    /// as one more quadrilateral, widens its rectangle to hold both, and removes the later annotation (ISO 32000-1, 14.8.4.4.2: the link
    /// element holds one object reference, and the annotation names the area of each line in `/QuadPoints`).
    func absorbLinkAnnotation(at line: Int, into index: Int) {
        guard index < line, line == linkAnnotations.count - 1 else {
            return
        }
        let added = linkAnnotations[line]
        var target = linkAnnotations[index]
        if target.quadPoints.isEmpty {
            target.quadPoints = target.rectangleQuadPoints
        }
        target.quadPoints += added.rectangleQuadPoints
        let minX = min(target.x, added.x)
        let minY = min(target.y, added.y)
        let maxX = max(target.x + target.width, added.x + added.width)
        let maxY = max(target.y + target.height, added.y + added.height)
        target.x = minX
        target.y = minY
        target.width = maxX - minX
        target.height = maxY - minY
        linkAnnotations[index] = target
        linkAnnotations.removeLast()
    }

    private(set) var headingDestinations: [PDFHeadingDestination] = []
    private(set) var namedDestinations: [PDFHeadingDestination] = []
    private(set) var resourceUsage = PDFPageResourceUsage()

    var commands: String {
        contentStream.serialized
    }

    func beginMarkedContent(tag: PDFSyntax.Name, mcid: Int) {
        contentStream.append(.beginMarkedContent(tag, mcid: mcid))
    }

    func beginActualText(_ text: String) {
        contentStream.append(.beginActualText(PDFSyntax.LiteralString(PDFTextEncoding.portableText(for: text))))
    }

    func beginArtifact() {
        contentStream.append(.beginArtifact)
    }

    /// Everything appended from here on is page content. Call once, after the page
    /// background has been drawn.
    func markContentStart() {
        contentStream.markContentStart()
    }

    /// Fills a rectangle beneath everything already drawn on this page, above the
    /// page background.
    ///
    /// Wrapped in `q`/`Q` so the inserted fill color cannot leak into the operators
    /// that follow, which were emitted assuming the graphics state they left behind.
    func insertBackgroundRectangle(
        x: Double,
        y: Double,
        width: Double,
        height: Double,
        fill: MarkdownPDF.Style.Color,
        asArtifact: Bool,
    ) {
        var operators: [PDFContentStream.Operator] = [.saveGraphicsState]
        if asArtifact {
            operators.append(.beginArtifact)
        }
        operators.append(contentsOf: [
            .setFillColor(fill),
            .rectangle(x: x, y: y, width: width, height: height),
            .fill,
        ])
        if asArtifact {
            operators.append(.endMarkedContent)
        }
        operators.append(.restoreGraphicsState)
        contentStream.insertAtContentStart(operators)
    }

    func endMarkedContent() {
        contentStream.append(.endMarkedContent)
    }

    func drawTextRun(
        _ run: PDFTextRun,
        x: Double,
        y: Double,
        fontSet: MarkdownPDF.Render.Options.FontSet,
    ) {
        let baselineY = y + run.baselineOffset
        resourceUsage.useFont(run.font)
        setFillColor(run.color)
        contentStream.append(run.lettering.apply(to: [
            .beginText,
            .setFont(PDFSyntax.Name(run.font.rawValue), size: run.size),
            .moveText(x: x, y: baselineY),
            .showText(PDFSyntax.LiteralString(run.portableText)),
            .endText,
        ], size: run.size, color: run.color))

        let width = run.width(fontSet: fontSet)
        drawDecorations(for: run, x: x, y: baselineY, width: width)
    }

    /// A run whose own font is not embedded: the characters WinAnsi cannot hold are drawn from the embedded faces, not folded to stand-in letters. Kept
    /// out of line, and passing no font entry by value, so the frame of ``drawTextRun(_:x:y:fontSet:embeddedFonts:)``, which sits at the bottom of every
    /// deep block nesting, stays as small as it was (a 100-level list is close to the stack of a test thread).
    @inline(never)
    private func drawRunWithoutEmbeddedFace(_ run: PDFTextRun, x: Double, y: Double, fontSet: MarkdownPDF.Render.Options.FontSet, embeddedFonts: PDFEmbeddedFontCatalog) throws {
        guard embeddedFonts.mayBeSplitWithoutEmbeddedFace(run) else {
            drawTextRun(run, x: x, y: y, fontSet: fontSet)
            return
        }
        try drawSplitRun(run, x: x, y: y, fontSet: fontSet, embeddedFonts: embeddedFonts)
    }

    @inline(never)
    private func drawSplitRun(_ run: PDFTextRun, x: Double, y: Double, fontSet: MarkdownPDF.Render.Options.FontSet, embeddedFonts: PDFEmbeddedFontCatalog) throws {
        if let pieces = try embeddedFonts.standardPieces(of: run, fontSet: fontSet) {
            try drawPieces(pieces, of: run, embeddedFonts: embeddedFonts, fallbackResource: nil, x: x, baselineY: y + run.baselineOffset)
            return
        }
        drawTextRun(run, x: x, y: y, fontSet: fontSet)
    }

    /// The text of a piece of a run in its base-14 font at the baseline `baselineY`, without decorations (the decorations cover the whole run once).
    private func drawStandardText(_ run: PDFTextRun, x: Double, baselineY: Double) {
        resourceUsage.useFont(run.font)
        setFillColor(run.color)
        contentStream.append(run.lettering.apply(to: [
            .beginText,
            .setFont(PDFSyntax.Name(run.font.rawValue), size: run.size),
            .moveText(x: x, y: baselineY),
            .showText(PDFSyntax.LiteralString(run.portableText)),
            .endText,
        ], size: run.size, color: run.color))
    }

    func drawTextRun(
        _ run: PDFTextRun,
        x: Double,
        y: Double,
        fontSet: MarkdownPDF.Render.Options.FontSet,
        embeddedFonts: PDFEmbeddedFontCatalog,
    ) throws {
        guard let entry = embeddedFonts.entry(for: run.font) else {
            try drawRunWithoutEmbeddedFace(run, x: x, y: y, fontSet: fontSet, embeddedFonts: embeddedFonts)
            return
        }

        if let pieces = try embeddedFonts.pieces(of: run, entry: entry) {
            try drawPieces(pieces, of: run, embeddedFonts: embeddedFonts, fallbackResource: entry.resource, x: x, baselineY: y + run.baselineOffset)
            return
        }
        let mapping = try embeddedFonts.shapedMapping(for: run, entry: entry)
        let baselineY = y + run.baselineOffset
        try drawCIDText(
            mapping: mapping,
            fontResource: entry.resource,
            fontSize: run.size,
            x: x,
            y: baselineY,
            color: run.color,
            lettering: run.lettering,
        )
        drawDecorations(for: run, x: x, y: baselineY, width: mapping.totalAdvance)
    }

    /// Draws the pieces of a run that holds colour emoji, left to right from `x`: plain text through its own face, each emoji as its layers
    /// (each layer glyph shown in its palette colour at the same pen position, the first at the bottom) inside one `/ActualText` span, so a
    /// text extractor reads the emoji and not the layer glyphs. Decorations (underline, strikethrough) cover the whole run once.
    private func drawPieces(
        _ pieces: [PDFEmbeddedFontCatalog.Piece],
        of run: PDFTextRun,
        embeddedFonts: PDFEmbeddedFontCatalog,
        fallbackResource: PDFEmbeddedFontResource?,
        x: Double,
        baselineY: Double,
    ) throws {
        var penX = x
        for piece in pieces {
            switch piece {
            case let .text(pieceRun, mapping):
                // A stretch drawn in a fallback face carries that face as its font; the others keep the face of the run.
                guard let resource = embeddedFonts.entry(for: pieceRun.font)?.resource ?? fallbackResource else { continue }
                try drawCIDText(mapping: mapping, fontResource: resource, fontSize: pieceRun.size, x: penX, y: baselineY, color: pieceRun.color, lettering: run.lettering)
            case let .standard(pieceRun, _):
                drawStandardText(pieceRun, x: penX, baselineY: baselineY)
            case let .emoji(cluster, drawing, _):
                guard let colorEmoji = embeddedFonts.colorEmoji else { continue }
                // One `/ActualText` span holds the emoji: the invisible base glyph, whose `/ToUnicode` entry is the emoji, and the layers as paths.
                let utf16: [UInt16] = [0xFEFF] + Array(cluster.text.utf16)
                contentStream.append([.beginActualTextUTF16(PDFSyntax.HexString(twoByteCodes: utf16))])
                try drawInvisibleCIDText(mapping: drawing.base, fontResource: colorEmoji.resource, fontSize: run.size, x: penX, y: baselineY)
                let scale = run.size / drawing.unitsPerEm
                for layer in drawing.layers {
                    drawOutline(layer.segments, color: layer.color ?? run.color, alpha: layer.alpha, scale: scale, x: penX, y: baselineY)
                }
                contentStream.append([.endMarkedContent])
            }
            penX += piece.advance
        }
        drawDecorations(for: run, x: x, y: baselineY, width: penX - x)
    }

    /// A tall bracket of a formula: a ready form as text, a joined one as one filled path over its invisible character, which keeps it readable.
    func drawMathGlyph(_ glyph: MathTypeset.Layout.Glyph, glyphs: PDFMathGlyphs, fontResource: PDFEmbeddedFontResource, x: Double, y: Double) throws {
        let color = glyph.color.pdfColor
        if let mapping = try glyphs.text(of: glyph) {
            try drawCIDText(mapping: mapping, fontResource: fontResource, fontSize: glyph.size, x: x, y: y, color: color)
            return
        }
        // A face that draws the bracket by another character has none for this one; the text of the formula still names it.
        if let character = try? glyphs.mapper.map(text: glyph.text, fontSize: glyph.size).shapedText() {
            // On the line of the bracket, not at its foot: a reader that orders text by its place then finds it in its place.
            try drawInvisibleCIDText(mapping: character, fontResource: fontResource, fontSize: glyph.size, x: x, y: y + glyphs.line(of: glyph))
        }
        drawOutline(glyphs.segments(of: glyph), color: color, scale: 1, x: x, y: y)
    }

    /// A run that is in the page and not on it, for a drawing that stands for text.
    func drawInvisibleText(_ run: PDFTextRun, x: Double, y: Double, embeddedFonts: PDFEmbeddedFontCatalog) throws {
        if let entry = embeddedFonts.entry(for: run.font) {
            let mapping = try embeddedFonts.shapedMapping(for: run, entry: entry)
            try drawInvisibleCIDText(mapping: mapping, fontResource: entry.resource, fontSize: run.size, x: x, y: y)
            return
        }
        resourceUsage.useFont(run.font)
        contentStream.append([
            .beginText,
            .setTextRenderingMode(3),
            .setFont(PDFSyntax.Name(run.font.rawValue), size: run.size),
            .moveText(x: x, y: y),
            .showText(PDFSyntax.LiteralString(run.portableText)),
            .setTextRenderingMode(0),
            .endText,
        ])
    }

    /// Text that is in the page and not on it (render mode 3): the glyph is registered with the font and carries its text for extraction, and paints
    /// nothing.
    private func drawInvisibleCIDText(
        mapping: ShapedTextMapping,
        fontResource: PDFEmbeddedFontResource,
        fontSize: Double,
        x: Double,
        y: Double,
    ) throws {
        try resourceUsage.useEmbeddedFont(fontResource, mapping: mapping)
        contentStream.append([
            .beginText,
            .setTextRenderingMode(3),
            .setFont(PDFSyntax.Name(fontResource.resourceName), size: fontSize),
            .moveText(x: x, y: y),
            .showCIDText(mapping.clusters.flatMap(\.pdfCharacterCodes)),
            .setTextRenderingMode(0),
            .endText,
        ])
    }

    /// A glyph outline filled in `color`, scaled by `scale` and placed with its origin at `x`, `y`. The points are scaled here and the matrix only
    /// places them: a page keeps three decimals of a number, too few for the scale from font units to points.
    private func drawOutline(_ segments: [TrueTypeGlyphOutline.Segment], color: MarkdownPDF.Style.Color, alpha: Int = 255, scale: Double, x: Double, y: Double) {
        guard !segments.isEmpty else { return }
        var operators: [PDFContentStream.Operator] = [.saveGraphicsState, .setFillColor(color), .concatenateMatrix(a: 1, b: 0, c: 0, d: 1, e: x, f: y)]
        // A layer with an alpha below 255 (a shadow, a highlight) is filled under a graphics state with that fill alpha; alpha 0 paints nothing.
        if alpha <= 0 {
            return
        }
        if alpha < 255 {
            resourceUsage.useFillAlpha(alpha)
            operators.insert(.setExtGState(PDFSyntax.Name(PDFPageResourceUsage.fillAlphaResourceName(alpha))), at: 1)
        }
        for segment in segments {
            switch segment {
            case let .move(point): operators.append(.moveTo(x: point.x * scale, y: point.y * scale))
            case let .line(point): operators.append(.lineTo(x: point.x * scale, y: point.y * scale))
            case let .curve(c1, c2, end):
                operators.append(.curveTo(
                    x1: c1.x * scale, y1: c1.y * scale, x2: c2.x * scale, y2: c2.y * scale, x3: end.x * scale, y3: end.y * scale,
                ))
            case .close: operators.append(.closePath)
            }
        }
        operators += [.fill, .restoreGraphicsState]
        contentStream.append(operators)
    }

    func drawCIDText(
        mapping: TrueTypeGlyphMapper.TextMapping,
        fontResource: PDFEmbeddedFontResource,
        fontSize: Double,
        x: Double,
        y: Double,
        color: MarkdownPDF.Style.Color = .black,
        lettering: PDFTextRun.Lettering = .plain,
    ) throws {
        try drawCIDText(
            mapping: mapping.shapedText(),
            fontResource: fontResource,
            fontSize: fontSize,
            x: x,
            y: y,
            color: color,
            lettering: lettering,
        )
    }

    func drawCIDText(
        mapping: ShapedTextMapping,
        fontResource: PDFEmbeddedFontResource,
        fontSize: Double,
        x: Double,
        y: Double,
        color: MarkdownPDF.Style.Color = .black,
        rightToLeft: Bool = false,
        lettering: PDFTextRun.Lettering = .plain,
        decorationsFor decoratedRun: PDFTextRun? = nil,
    ) throws {
        guard !mapping.glyphs.isEmpty else {
            return
        }

        try resourceUsage.useEmbeddedFont(fontResource, mapping: mapping)
        setFillColor(color)
        // The mapping is in logical order. For an RTL run the glyphs are emitted in
        // reversed (visual) order so the last logical glyph is drawn leftmost; the
        // `/ToUnicode` CMap and `/W` advances are per character-code and so unaffected
        // by the emission order, keeping extraction faithful.
        let orderedClusters = rightToLeft ? Array(mapping.clusters.reversed()) : mapping.clusters
        let orderedGlyphs = orderedClusters.flatMap(\.glyphs)
        let font = PDFSyntax.Name(fontResource.resourceName)
        // A run whose glyphs all sit on the baseline (no GPOS placement) is shown in a
        // single operator, byte-identical to before mark positioning existed. Only a
        // run carrying a placement offset takes the per-glyph positioned path.
        var operators: [PDFContentStream.Operator] = if orderedGlyphs.allSatisfy({ $0.offset == .zero }) {
            [
                .beginText,
                .setFont(font, size: fontSize),
                .moveText(x: x, y: y),
                .showCIDText(orderedClusters.flatMap(\.pdfCharacterCodes)),
                .endText,
            ]
        } else {
            positionedTextOperators(orderedGlyphs, font: font, fontSize: fontSize, x: x, y: y)
        }
        operators = lettering.apply(to: operators, size: fontSize, color: color)
        // A missing glyph shares code 0 with every other missing glyph, so it cannot
        // carry a unique ToUnicode entry. Preserve the authored run through ActualText
        // while the font's .notdef outline provides the visible missing-glyph signal.
        //
        // An RTL run drawn in visual order also needs this override when a composed
        // base+mark glyph would otherwise make extraction place the mark first. The
        // replacement is visual order because extractors reapply bidi to ActualText.
        let containsNotdef = mapping.glyphs.contains { $0.glyphID == 0 }
        if containsNotdef || (rightToLeft && mapping.needsActualTextOverride) {
            let actualText = rightToLeft
                ? String(String.UnicodeScalarView(mapping.toUnicodeText.unicodeScalars.reversed()))
                : mapping.toUnicodeText
            let utf16: [UInt16] = [0xFEFF] + Array(actualText.utf16)
            operators = [.beginActualTextUTF16(PDFSyntax.HexString(twoByteCodes: utf16))]
                + operators + [.endMarkedContent]
        }
        // One cluster reads the same from either side.
        if rightToLeft, mapping.clusters.count > 1 {
            operators = [.beginVisualOrder] + operators + [.endMarkedContent]
        }
        contentStream.append(operators)
        if let decoratedRun {
            drawDecorations(for: decoratedRun, x: x, y: y, width: mapping.totalAdvance)
        }
    }

    /// Emits each glyph individually, positioning it with a text-line move so a mark's
    /// GPOS offset places it off the pen. Successive `moveText` operators accumulate on
    /// the text line matrix independently of the glyph advances `showCIDText` applies,
    /// so the pen is tracked here from each glyph's own advance plus its offset; the
    /// font `/W` advances are not relied on for placement in this path.
    ///
    /// The `/ToUnicode` CMap keeps the run recoverable (character codes and order are
    /// unchanged from the single-show path). One extractor, Poppler's `pdftotext`,
    /// inserts spurious spaces inside a positioned run because its word-segmentation
    /// heuristic keys off the per-glyph moves; extractors that honor `/ToUnicode`
    /// (mutool, Preview, Acrobat) recover the text intact.
    private func positionedTextOperators(
        _ glyphs: [ShapedTextMapping.Glyph],
        font: PDFSyntax.Name,
        fontSize: Double,
        x: Double,
        y: Double,
    ) -> [PDFContentStream.Operator] {
        var operators: [PDFContentStream.Operator] = [
            .beginText,
            .setFont(font, size: fontSize),
            .moveText(x: x, y: y),
        ]
        var penX = 0.0
        var previousX = 0.0
        var previousY = 0.0
        for glyph in glyphs {
            let targetX = penX + glyph.offset.x
            let targetY = glyph.offset.y
            operators.append(.moveText(x: targetX - previousX, y: targetY - previousY))
            operators.append(.showCIDText([glyph.pdfCharacterCode]))
            previousX = targetX
            previousY = targetY
            penX += glyph.advance
        }
        operators.append(.endText)
        return operators
    }

    /// Draws a vertical (top-to-bottom) CJK run: each glyph is placed at its own baseline
    /// `positions[i]` with a text-line move, upright, its horizontal advance overridden by
    /// the explicit position (the pen is not relied on, exactly as the mark-positioned
    /// path). The content is emitted in logical (reading) order, so a reading-order text
    /// extractor (`pdftotext -raw`, MuPDF) recovers it exactly; a geometry-only extractor
    /// (default `pdftotext`) re-sorts a multi-column block left to right and scrambles it,
    /// because placement is explicit and the PDF carries no vertical writing mode or `/W2`,
    /// which also leaves a viewer's vertical text-selection geometry approximate. These are
    /// the known gaps of explicit vertical placement without a vertical CMap.
    func drawVerticalText(
        mapping: ShapedTextMapping,
        positions: [Point],
        fontResource: PDFEmbeddedFontResource,
        fontSize: Double,
        color: MarkdownPDF.Style.Color = .black,
    ) throws {
        let glyphs = mapping.glyphs
        guard !glyphs.isEmpty else {
            return
        }
        // The renderer builds one position per glyph; a mismatch is a caller bug that would
        // otherwise silently drop or misplace glyphs, so fail fast rather than draw garbage.
        precondition(glyphs.count == positions.count, "vertical draw needs one position per glyph")
        try resourceUsage.useEmbeddedFont(fontResource, mapping: mapping)
        setFillColor(color)
        let font = PDFSyntax.Name(fontResource.resourceName)
        var operators: [PDFContentStream.Operator] = [.beginText, .setFont(font, size: fontSize)]
        var previous = Point(x: 0, y: 0)
        for (index, glyph) in glyphs.enumerated() {
            let position = positions[index]
            operators.append(.moveText(x: position.x - previous.x, y: position.y - previous.y))
            operators.append(.showCIDText([glyph.pdfCharacterCode]))
            previous = position
        }
        operators.append(.endText)
        contentStream.append(operators)
    }

    func addHeadingDestination(_ destination: PDFHeadingDestination) {
        headingDestinations.append(destination)
    }

    func addNamedDestination(_ destination: PDFHeadingDestination) {
        namedDestinations.append(destination)
    }

    func drawLine(
        x1: Double,
        y1: Double,
        x2: Double,
        y2: Double,
        width: Double,
        color: MarkdownPDF.Style.Color = .black,
        dashed: Bool = false,
    ) {
        setStrokeColor(color)
        var operations: [PDFContentStream.Operator] = [.setLineWidth(width)]
        if dashed {
            operations.append(.setDash(lengths: [2.4, 1.8], phase: 0))
        }
        operations.append(contentsOf: [
            .moveTo(x: x1, y: y1),
            .lineTo(x: x2, y: y2),
            .stroke,
        ])
        if dashed {
            operations.append(.setDash(lengths: [], phase: 0))
        }
        contentStream.append(operations)
    }

    func drawPolyline(
        points: [Point],
        width: Double,
        color: MarkdownPDF.Style.Color = .black,
    ) {
        guard let first = points.first, points.count > 1 else {
            return
        }

        setStrokeColor(color)
        contentStream.append(
            [
                .setLineWidth(width),
                .moveTo(x: first.x, y: first.y),
            ] + points.dropFirst().map { .lineTo(x: $0.x, y: $0.y) } + [
                .stroke,
            ],
        )
    }

    func drawPolygon(
        points: [Point],
        stroke: MarkdownPDF.Style.Color? = .black,
        fill: MarkdownPDF.Style.Color? = nil,
        lineWidth: Double = 0.5,
    ) {
        guard let first = points.first, points.count > 1 else {
            return
        }

        if let fill, let stroke {
            setFillColor(fill)
            setStrokeColor(stroke)
            contentStream.append(
                [
                    .setLineWidth(lineWidth),
                    .moveTo(x: first.x, y: first.y),
                ] + points.dropFirst().map { .lineTo(x: $0.x, y: $0.y) } + [
                    .closePath,
                    .fillAndStroke,
                ],
            )
        } else if let fill {
            setFillColor(fill)
            contentStream.append(
                [
                    .moveTo(x: first.x, y: first.y),
                ] + points.dropFirst().map { .lineTo(x: $0.x, y: $0.y) } + [
                    .closePath,
                    .fill,
                ],
            )
        } else if let stroke {
            setStrokeColor(stroke)
            contentStream.append(
                [
                    .setLineWidth(lineWidth),
                    .moveTo(x: first.x, y: first.y),
                ] + points.dropFirst().map { .lineTo(x: $0.x, y: $0.y) } + [
                    .closePath,
                    .stroke,
                ],
            )
        }
    }

    func drawCircle(
        x: Double,
        y: Double,
        radius: Double,
        stroke: MarkdownPDF.Style.Color? = .black,
        fill: MarkdownPDF.Style.Color? = nil,
        lineWidth: Double = 0.5,
    ) {
        let kappa = 0.5522847498307936 * radius
        let operators: [PDFContentStream.Operator] = [
            .moveTo(x: x + radius, y: y),
            .curveTo(x1: x + radius, y1: y + kappa, x2: x + kappa, y2: y + radius, x3: x, y3: y + radius),
            .curveTo(x1: x - kappa, y1: y + radius, x2: x - radius, y2: y + kappa, x3: x - radius, y3: y),
            .curveTo(x1: x - radius, y1: y - kappa, x2: x - kappa, y2: y - radius, x3: x, y3: y - radius),
            .curveTo(x1: x + kappa, y1: y - radius, x2: x + radius, y2: y - kappa, x3: x + radius, y3: y),
            .closePath,
        ]
        drawPath(operators: operators, stroke: stroke, fill: fill, lineWidth: lineWidth)
    }

    func drawPieSlice(
        centerX: Double,
        centerY: Double,
        radius: Double,
        startAngle: Double,
        endAngle: Double,
        stroke: MarkdownPDF.Style.Color? = .white,
        fill: MarkdownPDF.Style.Color,
        lineWidth: Double = 0.5,
    ) {
        let sweep = endAngle - startAngle
        if abs(abs(sweep) - Double.pi * 2) < 0.0001 {
            drawCircle(x: centerX, y: centerY, radius: radius, stroke: stroke, fill: fill, lineWidth: lineWidth)
            return
        }

        let start = arcPoint(centerX: centerX, centerY: centerY, radius: radius, angle: startAngle)
        var operators: [PDFContentStream.Operator] = [
            .moveTo(x: centerX, y: centerY),
            .lineTo(x: start.x, y: start.y),
        ]
        operators += arcOperators(centerX: centerX, centerY: centerY, radius: radius, startAngle: startAngle, endAngle: endAngle)
        operators += [
            .lineTo(x: centerX, y: centerY),
            .closePath,
        ]
        drawPath(operators: operators, stroke: stroke, fill: fill, lineWidth: lineWidth)
    }

    /// One slice of a doughnut: the area between the circles of `innerRadius` and `outerRadius` inside the sweep. The path
    /// runs along the outer arc, across to the inner circle, back along the inner arc and closes. A whole turn is two
    /// half turns without a seam line, because one closed ring path cannot leave the hole open under the nonzero rule.
    func drawRingSlice(
        centerX: Double,
        centerY: Double,
        innerRadius: Double,
        outerRadius: Double,
        startAngle: Double,
        endAngle: Double,
        stroke: MarkdownPDF.Style.Color? = .white,
        fill: MarkdownPDF.Style.Color,
        lineWidth: Double = 0.5,
    ) {
        let sweep = endAngle - startAngle
        if abs(abs(sweep) - Double.pi * 2) < 0.0001 {
            let middle = startAngle + sweep / 2
            for (from, to) in [(startAngle, middle), (middle, endAngle)] {
                drawRingSlice(
                    centerX: centerX,
                    centerY: centerY,
                    innerRadius: innerRadius,
                    outerRadius: outerRadius,
                    startAngle: from,
                    endAngle: to,
                    stroke: nil,
                    fill: fill,
                    lineWidth: lineWidth,
                )
            }
            return
        }

        let outerStart = arcPoint(centerX: centerX, centerY: centerY, radius: outerRadius, angle: startAngle)
        let innerEnd = arcPoint(centerX: centerX, centerY: centerY, radius: innerRadius, angle: endAngle)
        var operators: [PDFContentStream.Operator] = [.moveTo(x: outerStart.x, y: outerStart.y)]
        operators += arcOperators(centerX: centerX, centerY: centerY, radius: outerRadius, startAngle: startAngle, endAngle: endAngle)
        operators.append(.lineTo(x: innerEnd.x, y: innerEnd.y))
        operators += arcOperators(centerX: centerX, centerY: centerY, radius: innerRadius, startAngle: endAngle, endAngle: startAngle)
        operators.append(.closePath)
        drawPath(operators: operators, stroke: stroke, fill: fill, lineWidth: lineWidth)
    }

    func drawRectangle(
        x: Double,
        y: Double,
        width: Double,
        height: Double,
        stroke: MarkdownPDF.Style.Color? = .black,
        fill: MarkdownPDF.Style.Color? = nil,
        lineWidth: Double = 0.5,
    ) {
        if let fill {
            setFillColor(fill)
            contentStream.append([
                .rectangle(x: x, y: y, width: width, height: height),
                .fill,
            ])
        }
        if let stroke {
            setStrokeColor(stroke)
            contentStream.append([
                .setLineWidth(lineWidth),
                .rectangle(x: x, y: y, width: width, height: height),
                .stroke,
            ])
        }
    }

    /// A rectangle with rounded corners: the path starts at the top of the left corner's arc, so a box at `x` begins at `x + radius`.
    func drawRoundedRectangle(
        x: Double,
        y: Double,
        width: Double,
        height: Double,
        radius: Double,
        stroke: MarkdownPDF.Style.Color? = .black,
        fill: MarkdownPDF.Style.Color? = nil,
        lineWidth: Double = 0.5,
    ) {
        let r = min(radius, width / 2, height / 2)
        let k = 0.5522847498307936 * r
        let right = x + width
        let top = y + height
        let operators: [PDFContentStream.Operator] = [
            .moveTo(x: x + r, y: y),
            .lineTo(x: right - r, y: y),
            .curveTo(x1: right - r + k, y1: y, x2: right, y2: y + r - k, x3: right, y3: y + r),
            .lineTo(x: right, y: top - r),
            .curveTo(x1: right, y1: top - r + k, x2: right - r + k, y2: top, x3: right - r, y3: top),
            .lineTo(x: x + r, y: top),
            .curveTo(x1: x + r - k, y1: top, x2: x, y2: top - r + k, x3: x, y3: top - r),
            .lineTo(x: x, y: y + r),
            .curveTo(x1: x, y1: y + r - k, x2: x + r - k, y2: y, x3: x + r, y3: y),
            .closePath,
        ]
        drawPath(operators: operators, stroke: stroke, fill: fill, lineWidth: lineWidth)
    }

    /// A cubic Bezier curve from `start` to `end` through two control points, stroked.
    func drawCurve(
        from start: Point,
        control1: Point,
        control2: Point,
        to end: Point,
        width: Double,
        color: MarkdownPDF.Style.Color,
    ) {
        let operators: [PDFContentStream.Operator] = [
            .moveTo(x: start.x, y: start.y),
            .curveTo(x1: control1.x, y1: control1.y, x2: control2.x, y2: control2.y, x3: end.x, y3: end.y),
        ]
        drawPath(operators: operators, stroke: color, fill: nil, lineWidth: width)
    }

    func drawImage(
        name: String,
        x: Double,
        y: Double,
        width: Double,
        height: Double,
    ) {
        resourceUsage.useImageXObject(named: name)
        contentStream.append([
            .saveGraphicsState,
            .concatenateMatrix(a: width, b: 0, c: 0, d: height, e: x, f: y),
            .drawXObject(PDFSyntax.Name(name)),
            .restoreGraphicsState,
        ])
    }

    private func setFillColor(_ color: MarkdownPDF.Style.Color) {
        contentStream.append(.setFillColor(color))
    }

    private func setStrokeColor(_ color: MarkdownPDF.Style.Color) {
        contentStream.append(.setStrokeColor(color))
    }

    private func drawPath(
        operators: [PDFContentStream.Operator],
        stroke: MarkdownPDF.Style.Color?,
        fill: MarkdownPDF.Style.Color?,
        lineWidth: Double,
    ) {
        guard !operators.isEmpty else {
            return
        }

        if let fill, let stroke {
            setFillColor(fill)
            setStrokeColor(stroke)
            contentStream.append([.setLineWidth(lineWidth)] + operators + [.fillAndStroke])
        } else if let fill {
            setFillColor(fill)
            contentStream.append(operators + [.fill])
        } else if let stroke {
            setStrokeColor(stroke)
            contentStream.append([.setLineWidth(lineWidth)] + operators + [.stroke])
        }
    }

    private func arcOperators(
        centerX: Double,
        centerY: Double,
        radius: Double,
        startAngle: Double,
        endAngle: Double,
    ) -> [PDFContentStream.Operator] {
        let sweep = endAngle - startAngle
        // A non-finite sweep reaches here when a caller's angle math overflowed,
        // e.g. a pie slice value large enough that `2 * pi * value` is +Inf and the
        // total is Inf, giving `Inf / Inf = NaN`. `Int(NaN)`/`Int(Inf)` traps and
        // aborts the whole render, so draw nothing for a degenerate arc.
        guard sweep.isFinite, sweep != 0 else {
            return []
        }

        let direction = sweep > 0 ? 1.0 : -1.0
        // A quarter-turn per Bezier segment, capped so an implausibly large sweep
        // cannot request an unbounded number of segments.
        let segmentCount = max(1, min(64, Int(ceil(abs(sweep) / (Double.pi / 2)))))
        let segmentSweep = sweep / Double(segmentCount)
        var angle = startAngle
        var operators: [PDFContentStream.Operator] = []

        for _ in 0 ..< segmentCount {
            let nextAngle = angle + segmentSweep
            let k = 4.0 / 3.0 * tan(abs(segmentSweep) / 4.0) * radius * direction
            let start = arcPoint(centerX: centerX, centerY: centerY, radius: radius, angle: angle)
            let end = arcPoint(centerX: centerX, centerY: centerY, radius: radius, angle: nextAngle)
            let control1 = Point(x: start.x - sin(angle) * k, y: start.y + cos(angle) * k)
            let control2 = Point(x: end.x + sin(nextAngle) * k, y: end.y - cos(nextAngle) * k)
            operators.append(.curveTo(
                x1: control1.x,
                y1: control1.y,
                x2: control2.x,
                y2: control2.y,
                x3: end.x,
                y3: end.y,
            ))
            angle = nextAngle
        }

        return operators
    }

    private func arcPoint(centerX: Double, centerY: Double, radius: Double, angle: Double) -> Point {
        Point(
            x: centerX + cos(angle) * radius,
            y: centerY + sin(angle) * radius,
        )
    }

    private func drawDecorations(
        for run: PDFTextRun,
        x: Double,
        y: Double,
        width: Double,
    ) {
        if run.underline {
            drawLine(
                x1: x,
                y1: y - 1.5,
                x2: x + width,
                y2: y - 1.5,
                width: 0.5,
                color: run.color,
            )
        }
        if run.strikethrough {
            drawLine(
                x1: x,
                y1: y + run.size * 0.32,
                x2: x + width,
                y2: y + run.size * 0.32,
                width: 0.5,
                color: run.color,
            )
        }
        if let destination = run.linkDestination, !destination.isEmpty, width > 0 {
            linkAnnotations.append(
                PDFLinkAnnotation(
                    x: x,
                    y: y - run.size * 0.25,
                    width: width,
                    height: run.size * 1.15,
                    destination: destination,
                ),
            )
        }
    }
}
