/// The parts of a line in the order they stand on the page, by the Unicode Bidirectional Algorithm (`MarkdownPDF.Bidi.Levels`).
struct BidiParagraphOrdering {
    enum Direction: Equatable {
        case leftToRight
        case rightToLeft

        /// The level of a paragraph that runs this way.
        var level: UInt8 {
            self == .leftToRight ? 0 : 1
        }
    }

    struct Paragraph: Equatable {
        var baseDirection: Direction
        var visualRuns: [Run]
    }

    struct Run: Equatable {
        /// Where the run stands in the text, with the controls inside it.
        var sourceScalarRange: Range<Int>
        /// The text as it is read, without controls.
        var sourceText: String
        /// The text from left to right, its brackets turned round where it runs from right to left.
        var displayText: String
        var direction: Direction
        var embeddingLevel: Int
    }

    /// - Parameters:
    ///   - direction: The direction of the paragraph the line is of; nil to take it from the line.
    ///   - boundaries: Scalar offsets at which a run begins although the direction goes on, where the style changes for example.
    ///   - paragraphLevels: The levels the paragraph gives the scalars of the line (``levels(ofLines:forced:direction:)``), one for each; nil to take them
    ///     from the line.
    func order(_ text: String, direction: Direction? = nil, boundaries: Set<Int> = [], paragraphLevels: [UInt8?]? = nil) -> Paragraph {
        let scalars = Array(text.unicodeScalars)
        let base: UInt8
        let levels: [UInt8?]
        if let direction, let paragraphLevels, paragraphLevels.count == scalars.count {
            base = direction.level
            levels = MarkdownPDF.Bidi.Levels.ofLine(paragraphLevels, scalars: scalars, base: base)
        } else {
            let line = MarkdownPDF.Bidi.Levels(scalars, direction: direction?.level)
            base = line.base
            levels = line.levels
        }
        var runs: [Run] = []
        var offset = 0
        var level = base
        for character in text {
            let range = offset ..< offset + character.unicodeScalars.count
            offset = range.upperBound
            // A control has done its work. What else was taken out, a joiner for example, stays with the character before it.
            guard !character.unicodeScalars.allSatisfy(Self.isControl) else {
                continue
            }
            level = levels[range].lazy.compactMap(\.self).first ?? level
            if let last = runs.last, last.embeddingLevel == Int(level), (last.sourceScalarRange.upperBound ... range.lowerBound).allSatisfy({ !boundaries.contains($0) }) {
                runs[runs.count - 1].sourceScalarRange = last.sourceScalarRange.lowerBound ..< range.upperBound
                runs[runs.count - 1].sourceText.append(character)
            } else {
                runs.append(Run(
                    sourceScalarRange: range,
                    sourceText: String(character),
                    displayText: "",
                    direction: level.isMultiple(of: 2) ? .leftToRight : .rightToLeft,
                    embeddingLevel: Int(level),
                ))
            }
        }
        MarkdownPDF.Bidi.Levels.reorder(&runs) { UInt8($0.embeddingLevel) }
        for index in runs.indices {
            let run = runs[index]
            if run.direction == .rightToLeft {
                runs[index] = Run(rightToLeft: run.sourceText, at: run.sourceScalarRange, level: run.embeddingLevel)
            } else {
                runs[index].displayText = run.sourceText
            }
        }
        return Paragraph(baseDirection: base == 0 ? .leftToRight : .rightToLeft, visualRuns: runs)
    }

    /// The levels of a paragraph that was broken into `lines`, line by line. What a control opens in one line goes on in the next, and a sign at the edge of a
    /// line sees the word on the other side of the break. `forced` holds the lines that end where the writer ended them: a space stands there.
    func levels(ofLines lines: [String], forced: Set<Int>, direction: Direction) -> [[UInt8?]] {
        var scalars: [UnicodeScalar] = []
        var ranges: [Range<Int>] = []
        for (index, line) in lines.enumerated() {
            let start = scalars.count
            scalars += line.unicodeScalars
            ranges.append(start ..< scalars.count)
            if forced.contains(index) {
                scalars.append(" ")
            }
        }
        let levels = MarkdownPDF.Bidi.Levels(scalars, direction: direction.level).levelsOfParagraph
        return ranges.map { Array(levels[$0]) }
    }

    /// The direction of a paragraph from its first letter that has one; from left to right when there is none.
    func direction(of text: String) -> Direction {
        MarkdownPDF.Bidi.Levels(text.unicodeScalars.map { $0 == "\n" ? " " : $0 }).base == 0 ? .leftToRight : .rightToLeft
    }

    /// Whether the line has to be ordered at all: it holds a letter that runs from right to left, or a control.
    func containsRightToLeftText(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            guard scalar.value >= 0x0590 else {
                return false
            }
            let type = MarkdownPDF.Bidi.Class(scalar)
            return type == .rightToLeft || type == .arabicLetter || type == .arabicNumber || Self.isControl(scalar)
        }
    }

    /// The controls of direction, which have no glyph: the marks, the embeddings, the overrides and the isolates.
    private static func isControl(_ scalar: UnicodeScalar) -> Bool {
        switch scalar.value {
        case 0x061C, 0x200E ... 0x200F, 0x202A ... 0x202E, 0x2066 ... 0x2069: true
        default: false
        }
    }

    /// The character whose glyph stands for this one in text from right to left: a bracket turned round, or the same.
    static func mirrored(_ character: Character) -> Character {
        guard character.unicodeScalars.count == 1, let scalar = character.unicodeScalars.first else {
            return character
        }
        return MarkdownPDF.Bidi.mirrored(scalar).map(Character.init) ?? character
    }
}

extension BidiParagraphOrdering.Run {
    init(rightToLeft text: String, at range: Range<Int>, level: Int) {
        self.init(
            sourceScalarRange: range,
            sourceText: text,
            displayText: String(text.reversed().map(BidiParagraphOrdering.mirrored)),
            direction: .rightToLeft,
            embeddingLevel: level,
        )
    }
}
