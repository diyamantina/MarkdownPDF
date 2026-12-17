extension MarkdownPDF.Bidi {
    /// The level of every scalar of a paragraph that is one line: even levels run from left to right, odd ones from right to left.
    ///
    /// The whole of the Unicode Bidirectional Algorithm for Unicode 17 (UAX 9, revision 51); the names of its rules stand at each step. Rule P1,
    /// the division into paragraphs, is the caller's; a paragraph separator inside the text ends what is open all the same.
    struct Levels: Equatable {
        /// The level of the paragraph, 0 or 1.
        let base: UInt8
        /// One level for each scalar; nil for a control that rule X9 takes out.
        let levels: [UInt8?]
        /// The same before rule L1, which is for lines: what ``ofLine(_:scalars:base:)`` takes when the paragraph has several.
        let levelsOfParagraph: [UInt8?]

        /// The levels of one line of a paragraph, from those of the paragraph: the white space at the end of the line goes back to `base` (L1).
        static func ofLine(_ levels: [UInt8?], scalars: [UnicodeScalar], base: UInt8) -> [UInt8?] {
            withTrailingSpaces(levels, classes: scalars.map(Class.init), base: base)
        }

        /// - Parameter direction: The level of the paragraph, or nil to take it from the text (rules P2 and P3).
        init(_ scalars: [UnicodeScalar], direction: UInt8? = nil) {
            self.init(classes: scalars.map(Class.init), scalars: scalars, direction: direction)
        }

        /// The same for classes with no scalars behind them, as a conformance file gives them: they hold no brackets.
        init(classes: [Class], scalars: [UnicodeScalar] = [], direction: UInt8? = nil) {
            let isolates = Isolates(classes)
            let base = direction ?? Self.firstStrong(of: classes, in: classes.indices, isolates) ?? 0
            var explicit = Explicit(classes, base: base, isolates)
            for sequence in explicit.sequences(isolates) {
                var resolver = Sequence(sequence, explicit: explicit, original: classes, scalars: scalars)
                resolver.resolve()
                for (index, level) in zip(sequence.indices, resolver.levels) {
                    explicit.levels[index] = level
                }
            }
            self.base = base
            levelsOfParagraph = explicit.levels
            levels = Self.withTrailingSpaces(explicit.levels, classes: classes, base: base)
        }

        /// The places of the scalars from left to right, without those that were taken out (rule L2).
        var visualOrder: [Int] {
            var order = levels.indices.filter { levels[$0] != nil }
            Self.reorder(&order) { levels[$0] ?? 0 }
            return order
        }

        /// Turns round, from the highest level to the lowest odd one, every stretch of elements at that level or above.
        static func reorder<Element>(_ elements: inout [Element], level: (Element) -> UInt8) {
            guard let highest = elements.map(level).max(), highest > 0 else {
                return
            }
            for current in stride(from: highest, through: 1, by: -1) {
                var start = 0
                while start < elements.count {
                    guard level(elements[start]) >= current else {
                        start += 1
                        continue
                    }
                    let end = elements[start...].firstIndex { level($0) < current } ?? elements.count
                    elements[start ..< end].reverse()
                    start = end
                }
            }
        }

        /// The level the first strong scalar asks for, isolates and what they hold left out; nil when there is none (P2, P3).
        fileprivate static func firstStrong(of classes: [Class], in range: Range<Int>, _ isolates: Isolates) -> UInt8? {
            var index = range.lowerBound
            while index < range.upperBound {
                switch classes[index] {
                case .leftToRight:
                    return 0
                case .rightToLeft, .arabicLetter:
                    return 1
                case .paragraphSeparator:
                    return nil
                case let type where type.opensIsolate:
                    guard let end = isolates.end[index] else {
                        return nil
                    }
                    index = end
                default:
                    break
                }
                index += 1
            }
            return nil
        }

        /// Separators, and white space before one or at the end of the line, go back to the level of the paragraph (L1).
        private static func withTrailingSpaces(_ levels: [UInt8?], classes: [Class], base: UInt8) -> [UInt8?] {
            var result = levels
            var isTrailing = true
            for index in levels.indices.reversed() {
                switch classes[index] {
                case .paragraphSeparator, .segmentSeparator:
                    isTrailing = true
                case .whitespace, .popDirectionalIsolate, .leftToRightIsolate, .rightToLeftIsolate, .firstStrongIsolate:
                    break
                default:
                    // What was taken out stands in nobody's way.
                    isTrailing = isTrailing && levels[index] == nil
                }
                if isTrailing, levels[index] != nil {
                    result[index] = base
                }
            }
            return result
        }
    }
}

private typealias Class = MarkdownPDF.Bidi.Class

/// Which isolate ends where (definition BD9).
private struct Isolates {
    /// The end of each isolate that has one, by its beginning.
    private(set) var end: [Int: Int] = [:]
    /// The ends that belong to a beginning.
    private(set) var matchedEnds: Set<Int> = []
    /// The beginnings that have none.
    private(set) var unclosed: Set<Int> = []

    init(_ classes: [Class]) {
        var open: [Int] = []
        for (index, type) in classes.enumerated() {
            if type.opensIsolate {
                open.append(index)
            } else if type == .popDirectionalIsolate, let start = open.popLast() {
                end[start] = index
                matchedEnds.insert(index)
            } else if type == .paragraphSeparator {
                unclosed.formUnion(open)
                open = []
            }
        }
        unclosed.formUnion(open)
    }
}

/// The levels the controls ask for, rules X1 to X9.
private struct Explicit {
    static let deepest: UInt8 = 125

    private struct Status {
        var level: UInt8
        var override: Class?
        var isIsolate: Bool
    }

    let base: UInt8
    var levels: [UInt8?]
    /// The classes after the overrides.
    private(set) var classes: [Class]

    init(_ classes: [Class], base: UInt8, _ isolates: Isolates) {
        self.base = base
        self.classes = classes
        levels = Array(repeating: nil, count: classes.count)

        let bottom = Status(level: base, override: nil, isIsolate: false)
        var below: [Status] = []
        var top = bottom
        var overflowIsolates = 0
        var overflowEmbeddings = 0
        var validIsolates = 0

        for (index, type) in classes.enumerated() {
            switch type {
            case .rightToLeftEmbedding, .leftToRightEmbedding, .rightToLeftOverride, .leftToRightOverride: // X2 to X5
                let isRightToLeft = type == .rightToLeftEmbedding || type == .rightToLeftOverride
                let level = Self.next(after: top.level, isRightToLeft: isRightToLeft)
                if level <= Self.deepest, overflowIsolates == 0, overflowEmbeddings == 0 {
                    below.append(top)
                    let override: Class? = type == .rightToLeftOverride ? .rightToLeft : type == .leftToRightOverride ? .leftToRight : nil
                    top = Status(level: level, override: override, isIsolate: false)
                } else if overflowIsolates == 0 {
                    overflowEmbeddings += 1
                }
            case .rightToLeftIsolate, .leftToRightIsolate, .firstStrongIsolate: // X5a to X5c
                put(index, top)
                let inside = index + 1 ..< (isolates.end[index] ?? classes.count)
                let isRightToLeft = type == .rightToLeftIsolate
                    || type == .firstStrongIsolate && MarkdownPDF.Bidi.Levels.firstStrong(of: classes, in: inside, isolates) == 1
                let level = Self.next(after: top.level, isRightToLeft: isRightToLeft)
                if level <= Self.deepest, overflowIsolates == 0, overflowEmbeddings == 0 {
                    validIsolates += 1
                    below.append(top)
                    top = Status(level: level, override: nil, isIsolate: true)
                } else {
                    overflowIsolates += 1
                }
            case .popDirectionalIsolate: // X6a
                if overflowIsolates > 0 {
                    overflowIsolates -= 1
                } else if validIsolates > 0 {
                    overflowEmbeddings = 0
                    while !top.isIsolate, let previous = below.popLast() {
                        top = previous
                    }
                    top = below.popLast() ?? bottom
                    validIsolates -= 1
                }
                put(index, top)
            case .popDirectionalFormat: // X7
                if overflowIsolates == 0 {
                    if overflowEmbeddings > 0 {
                        overflowEmbeddings -= 1
                    } else if !top.isIsolate, let previous = below.popLast() {
                        top = previous
                    }
                }
            case .boundaryNeutral:
                break
            case .paragraphSeparator: // X8
                (below, top) = ([], bottom)
                (overflowIsolates, overflowEmbeddings, validIsolates) = (0, 0, 0)
                levels[index] = base
            default: // X6
                put(index, top)
            }
        }
    }

    private mutating func put(_ index: Int, _ status: Status) {
        levels[index] = status.level
        classes[index] = status.override ?? classes[index]
    }

    private static func next(after level: UInt8, isRightToLeft: Bool) -> UInt8 {
        isRightToLeft ? (level + 1) | 1 : (level + 2) & ~1
    }

    /// Stretches of one level, joined across the isolates between them, with the direction before and after each (BD13 and X10).
    func sequences(_ isolates: Isolates) -> [IsolatingRun] {
        var runs: [[Int]] = []
        var runOfIndex: [Int: Int] = [:]
        for (index, level) in levels.enumerated() {
            guard let level else {
                continue
            }
            if let last = runs.last?.last, levels[last] == level {
                runs[runs.count - 1].append(index)
            } else {
                runs.append([index])
            }
            runOfIndex[index] = runs.count - 1
        }

        var result: [IsolatingRun] = []
        for run in runs {
            guard let first = run.first, let level = levels[first], !isolates.matchedEnds.contains(first) else {
                continue
            }
            var indices = run
            while let last = indices.last, let end = isolates.end[last], let next = runOfIndex[end] {
                indices += runs[next]
            }
            guard let last = indices.last else {
                continue
            }
            let before = levels[..<first].last { $0 != nil } ?? nil
            // An isolate that is never closed has the paragraph after it.
            let after = isolates.unclosed.contains(last) ? nil : levels[(last + 1)...].first { $0 != nil } ?? nil
            result.append(IsolatingRun(
                indices: indices,
                level: level,
                before: Self.direction(max(level, before ?? base)),
                after: Self.direction(max(level, after ?? base)),
            ))
        }
        return result
    }

    private static func direction(_ level: UInt8) -> Class {
        level.isMultiple(of: 2) ? .leftToRight : .rightToLeft
    }
}

private struct IsolatingRun {
    let indices: [Int]
    let level: UInt8
    /// The direction before the first scalar and after the last (`sos` and `eos`).
    let before: Class
    let after: Class
}

/// Rules W1 to W7, N0 to N2, I1 and I2 for one isolating run.
private struct Sequence {
    private let run: IsolatingRun
    private let original: [Class]
    private let scalars: [UnicodeScalar]
    private var types: [Class]

    init(_ run: IsolatingRun, explicit: Explicit, original: [Class], scalars: [UnicodeScalar]) {
        self.run = run
        self.original = run.indices.map { original[$0] }
        self.scalars = scalars.isEmpty ? [] : run.indices.map { scalars[$0] }
        types = run.indices.map { explicit.classes[$0] }
    }

    private var embedding: Class {
        run.level.isMultiple(of: 2) ? .leftToRight : .rightToLeft
    }

    var levels: [UInt8] {
        types.map { type in
            switch type {
            case .leftToRight: run.level + (run.level & 1) // I1, I2
            case .rightToLeft: run.level + (1 - run.level & 1)
            default: run.level + 2 - (run.level & 1)
            }
        }
    }

    mutating func resolve() {
        resolveMarks()
        resolveNumbers()
        resolveSeparators()
        resolveBrackets()
        resolveNeutrals()
    }

    /// W1: a mark takes the class of what it stands on.
    private mutating func resolveMarks() {
        var previous = run.before
        for index in types.indices {
            if types[index] == .nonspacingMark {
                types[index] = previous
            }
            previous = original[index].isIsolateControl ? .otherNeutral : types[index]
        }
    }

    /// W2 and W3: the digits after an Arabic letter are Arabic, and the letter runs from right to left.
    private mutating func resolveNumbers() {
        var strong = run.before
        for index in types.indices {
            switch types[index] {
            case .leftToRight, .rightToLeft, .arabicLetter:
                strong = types[index]
            case .europeanNumber where strong == .arabicLetter:
                types[index] = .arabicNumber
            default:
                break
            }
        }
        for index in types.indices where types[index] == .arabicLetter {
            types[index] = .rightToLeft
        }
    }

    /// W4 to W7: the signs inside a number and beside it belong to it, and a European number after a letter runs with the letter.
    private mutating func resolveSeparators() {
        for index in types.indices.dropFirst().dropLast() {
            switch (types[index - 1], types[index], types[index + 1]) {
            case (.europeanNumber, .europeanSeparator, .europeanNumber), (.europeanNumber, .commonSeparator, .europeanNumber):
                types[index] = .europeanNumber
            case (.arabicNumber, .commonSeparator, .arabicNumber):
                types[index] = .arabicNumber
            default:
                break
            }
        }
        forEachStretch(of: { $0 == .europeanTerminator }, do: { types, range in
            let isBesideNumber = range.lowerBound > 0 && types[range.lowerBound - 1] == .europeanNumber
                || range.upperBound < types.count && types[range.upperBound] == .europeanNumber
            return isBesideNumber ? .europeanNumber : nil
        })
        var strong = run.before
        for index in types.indices {
            switch types[index] {
            case .europeanSeparator, .europeanTerminator, .commonSeparator:
                types[index] = .otherNeutral
            case .leftToRight, .rightToLeft:
                strong = types[index]
            case .europeanNumber where strong == .leftToRight:
                types[index] = .leftToRight
            default:
                break
            }
        }
    }

    /// N0: both brackets of a pair take one direction, from what they hold or from what stands before them.
    private mutating func resolveBrackets() {
        guard !scalars.isEmpty else {
            return
        }
        for (open, close) in bracketPairs() {
            let inside = types[(open + 1) ..< close].compactMap(\.strongDirection)
            let direction: Class
            if inside.contains(embedding) {
                direction = embedding
            } else if let other = inside.first {
                let before = types[..<open].last { $0.strongDirection != nil }?.strongDirection ?? run.before
                direction = before == other ? other : embedding
            } else {
                continue
            }
            for bracket in [open, close] {
                types[bracket] = direction
                // The marks on a bracket go with it.
                for index in types.indices.suffix(from: bracket + 1) {
                    guard original[index] == .nonspacingMark else {
                        break
                    }
                    types[index] = direction
                }
            }
        }
    }

    /// The pairs in the order of their opening brackets (BD16).
    private func bracketPairs() -> [(open: Int, close: Int)] {
        var pairs: [(open: Int, close: Int)] = []
        var open: [(closing: UInt32, index: Int)] = []
        for (index, scalar) in scalars.enumerated() where types[index] == .otherNeutral {
            switch MarkdownPDF.Bidi.Bracket(scalar) {
            case let .opening(closing):
                guard open.count < 63 else {
                    return pairs.sorted { $0.open < $1.open }
                }
                open.append((closing, index))
            case let .closing(value):
                if let match = open.lastIndex(where: { $0.closing == value }) {
                    pairs.append((open[match].index, index))
                    open.removeSubrange(match...)
                }
            case nil:
                break
            }
        }
        return pairs.sorted { $0.open < $1.open }
    }

    /// N1 and N2: what has no direction takes the one on both its sides, or that of the run.
    private mutating func resolveNeutrals() {
        let run = run
        let embedding = embedding
        forEachStretch(of: \.isNeutral, do: { types, range in
            let before = range.lowerBound > 0 ? types[range.lowerBound - 1].strongDirection : run.before
            let after = range.upperBound < types.count ? types[range.upperBound].strongDirection : run.after
            return before == after ? before : embedding
        })
    }

    /// Gives every longest stretch of the classes asked for the class `replacement` returns, or leaves it for nil.
    private mutating func forEachStretch(of isMember: (Class) -> Bool, do replacement: ([Class], Range<Int>) -> Class?) {
        var start = 0
        while start < types.count {
            guard isMember(types[start]) else {
                start += 1
                continue
            }
            let end = types[start...].firstIndex { !isMember($0) } ?? types.count
            if let type = replacement(types, start ..< end) {
                for index in start ..< end {
                    types[index] = type
                }
            }
            start = end
        }
    }
}
