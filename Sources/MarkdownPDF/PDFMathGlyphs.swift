import MathTypeset

/// The glyphs of a math face by number, for brackets in the face's own tall forms.
struct PDFMathGlyphs {
    private enum Outlines {
        case cff(MathTypeset.OpenType.Outlines)
        case trueType(TrueTypeGlyphOutline)
    }

    let mapper: TrueTypeGlyphMapper
    private let variants: MathTypeset.OpenType.Table.Variants
    private let outlines: Outlines

    /// Nil when the face has no MATH table or its outlines cannot be read: a tall bracket is then the enlarged character.
    init?(mapper: TrueTypeGlyphMapper) {
        let metadata = mapper.metadata
        guard let variants = metadata.math?.variants else {
            return nil
        }
        func table(_ tag: String) -> [UInt8]? {
            guard let record = metadata.table(named: tag) else { return nil }
            let reader = TrueTypeByteReader(table: tag, bytes: mapper.fontData)
            return try? reader.bytes(in: Int(record.offset) ..< Int(record.offset) + Int(record.length))
        }
        if let glyf = table("glyf"), let loca = table("loca") {
            outlines = .trueType(TrueTypeGlyphOutline(
                glyf: glyf, loca: loca, longOffsets: metadata.head.indexToLocFormat != 0, glyphCount: Int(metadata.maxp.numGlyphs),
            ))
        } else if let bytes = table("CFF "), let read = try? MathTypeset.OpenType.Outlines(cff: bytes) {
            outlines = .cff(read)
        } else {
            return nil
        }
        self.mapper = mapper
        self.variants = variants
    }

    var source: MathTypeset.Layout.GlyphSource {
        .init(
            unitsPerEm: Double(mapper.metadata.head.unitsPerEm),
            variants: variants,
            glyphID: { character in
                let glyph = try? mapper.map(text: String(character), fontSize: 1).glyphs.first?.glyphID
                return glyph == 0 ? nil : glyph
            },
            advance: { glyphID in
                let advances = mapper.metadata.hmtx.advanceWidths
                return Int(glyphID) < advances.count ? Double(advances[Int(glyphID)]) : nil
            },
            bounds: { outline(of: $0)?.bounds },
        )
    }

    private func outline(of glyphID: UInt16) -> MathTypeset.OpenType.Outline? {
        switch outlines {
        case let .cff(outlines):
            return try? outlines.outline(ofGlyph: glyphID)
        case let .trueType(outlines):
            guard let segments = try? outlines.segments(forGlyph: glyphID) else { return nil }
            return MathTypeset.OpenType.Outline(elements: segments.map { segment in
                switch segment {
                case let .move(point): .move(.init(x: point.x, y: point.y))
                case let .line(point): .line(.init(x: point.x, y: point.y))
                case let .curve(first, second, end):
                    .curve(control1: .init(x: first.x, y: first.y), control2: .init(x: second.x, y: second.y), end: .init(x: end.x, y: end.y))
                case .close: .close
                }
            })
        }
    }

    /// A tall form of one glyph as text that reads as the bracket. Nil for a bracket joined from parts, which is a shape.
    func text(of glyph: MathTypeset.Layout.Glyph) throws -> ShapedTextMapping? {
        guard glyph.parts.count == 1, let part = glyph.parts.first, let scalar = glyph.text.unicodeScalars.first else {
            return nil
        }
        let drawn = try mapper.glyph(for: scalar, glyphID: part.glyphID, fontSize: glyph.size)
        return try .oneGlyphPerScalar(sourceText: String(scalar), glyphs: [drawn])
    }

    /// The baseline of the line a joined bracket stands in, above the origin of the bracket: where its ordinary character has its middle at the
    /// middle of the bracket.
    func line(of glyph: MathTypeset.Layout.Glyph) -> Double {
        let scale = glyph.size / Double(mapper.metadata.head.unitsPerEm)
        let inks = glyph.parts.compactMap { part in
            outline(of: part.glyphID)?.bounds.map { (low: $0.minY * scale + part.y, high: $0.maxY * scale + part.y) }
        }
        guard let low = inks.map(\.low).min(), let high = inks.map(\.high).max(),
              let character = glyph.text.first, let glyphID = source.glyphID(character), let ink = outline(of: glyphID)?.bounds
        else {
            return 0
        }
        return (low + high) / 2 - (ink.minY + ink.maxY) / 2 * scale
    }

    /// The outlines of all parts in points, each at its place: one path, so that no joint shows. Not in font units, because a page keeps three
    /// decimals of a number, too few for the scale of a font unit.
    func segments(of glyph: MathTypeset.Layout.Glyph) -> [TrueTypeGlyphOutline.Segment] {
        let scale = glyph.size / Double(mapper.metadata.head.unitsPerEm)
        return glyph.parts.flatMap { part -> [TrueTypeGlyphOutline.Segment] in
            func moved(_ point: MathTypeset.OpenType.Outline.Point) -> TrueTypeGlyphOutline.Point {
                .init(x: point.x * scale + part.x, y: point.y * scale + part.y)
            }
            return (outline(of: part.glyphID)?.elements ?? []).map { element in
                switch element {
                case let .move(point): .move(moved(point))
                case let .line(point): .line(moved(point))
                case let .curve(control1, control2, end): .curve(moved(control1), moved(control2), moved(end))
                case .close: .close
                }
            }
        }
    }
}
