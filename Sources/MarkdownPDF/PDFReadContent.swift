/// Turns the content stream of a page into the text it shows, for ``MarkdownPDF/Inspect/Reader``.
enum PDFReadContent {
    /// How the bytes of a shown string become text under one font.
    struct Font {
        var name: String
        /// 2 for a composite font, 1 for a simple one.
        var bytesPerCode: Int
        /// The `/ToUnicode` map, or nil for a simple font, which is read as WinAnsi.
        var toUnicode: [Int: String]?
        /// The advance of each code in thousandths of the font size, from `/Widths` or `/W`.
        var widths: [Int: Double] = [:]
        /// The advance of a code `widths` lacks.
        var defaultWidth = 0.0
        /// Whether the font's descriptor holds a font program.
        var isEmbedded = false

        /// The advance of the string at `size`, in points.
        func width(of bytes: [UInt8], size: Double) -> Double {
            var total = 0.0
            var index = 0
            while index + bytesPerCode <= bytes.count {
                let code = bytesPerCode == 2 ? Int(bytes[index]) << 8 | Int(bytes[index + 1]) : Int(bytes[index])
                index += bytesPerCode
                total += widths[code] ?? defaultWidth
            }
            return total * size / 1000
        }

        /// Each code of the string as its text and its advance at `size`, in points. `isSpace` is true for the one-byte code 32, the only one word spacing is added to.
        func characters(for bytes: [UInt8], size: Double) -> [(text: String, width: Double, isSpace: Bool)] {
            stride(from: 0, to: bytes.count - bytesPerCode + 1, by: bytesPerCode).map { index in
                let code = Array(bytes[index ..< index + bytesPerCode])
                return (text(for: code), width(of: code, size: size), code == [32])
            }
        }

        func text(for bytes: [UInt8]) -> String {
            var text = ""
            var index = 0
            while index + bytesPerCode <= bytes.count {
                let code = bytesPerCode == 2 ? Int(bytes[index]) << 8 | Int(bytes[index + 1]) : Int(bytes[index])
                index += bytesPerCode
                if let toUnicode {
                    // A code the map lacks has no known character.
                    text += toUnicode[code] ?? "\u{FFFD}"
                } else {
                    text.unicodeScalars.append(PDFTextEncoding.winAnsiScalar(for: UInt8(code)))
                }
            }
            return text
        }
    }

    /// The fonts of a page's resources, by resource name.
    /// `known` holds the fonts read so far, by object number, so that the pages that share a font read it once.
    static func fonts(in resources: [String: PDFReadValue], store: PDFReadObjects, known: inout [Int: Font]) throws -> [String: Font] {
        var fonts: [String: Font] = [:]
        // In the order of their names, so that a file that goes over a limit does so at the same place each time.
        for (resource, reference) in resources.sorted(by: { $0.key < $1.key }) {
            var object: Int?
            if case let .reference(number) = reference {
                object = number
                // A standard font without a name of its own is named by its resource, so it is not shared.
                if let font = known[number] {
                    fonts[resource] = font
                    continue
                }
            }
            let dictionary = try store.dictionary(reference, what: "the font /\(resource)")
            let composite = dictionary["Subtype"]?.name == "Type0"
            var toUnicode: [Int: String]?
            if case .stream = try store.resolve(dictionary["ToUnicode"]) {
                toUnicode = try characterMap(store.streamData(dictionary["ToUnicode"]), budget: store.budget)
            } else if composite {
                // A composite font with no map has no recoverable characters.
                toUnicode = [:]
            }
            var font = try Font(
                name: store.resolve(dictionary["BaseFont"]).name ?? resource,
                bytesPerCode: composite ? 2 : 1,
                toUnicode: toUnicode,
            )
            let descendants = try store.resolve(dictionary["DescendantFonts"]).array ?? []
            let descendant = try store.resolve(descendants.first).dictionary ?? [:]
            let descriptor = try store.resolve(composite ? descendant["FontDescriptor"] : dictionary["FontDescriptor"]).dictionary ?? [:]
            font.isEmbedded = ["FontFile", "FontFile2", "FontFile3"].contains { descriptor[$0] != nil }
            if composite {
                font.defaultWidth = try store.resolve(descendant["DW"]).number ?? 1000
                font.widths = try compositeWidths(store.resolve(descendant["W"]).array ?? [], store: store)
            } else if let first = try store.resolve(dictionary["FirstChar"]).integer("a font /FirstChar") {
                let widths = try store.resolve(dictionary["Widths"]).array ?? []
                try checkCodes(from: first, count: widths.count)
                try store.budget.name(codes: widths.count)
                for (offset, width) in widths.enumerated() {
                    font.widths[first + offset] = try store.resolve(width).number
                }
            } else {
                // A standard font carries no widths in the file. Its advances are the
                // engine's own tables, the ones the layout measured the text with.
                let metrics: StandardFont = if font.name.hasPrefix("Courier") || font.name.hasPrefix("SFMono") {
                    .courier
                } else if font.name.contains("Bold") {
                    .helveticaBold
                } else {
                    .helvetica
                }
                for byte in UInt8.min ... UInt8.max {
                    var character = String.UnicodeScalarView()
                    character.append(PDFTextEncoding.winAnsiScalar(for: byte))
                    font.widths[Int(byte)] = metrics.width(of: String(character), size: 1000, fontSet: .pdfBase)
                }
            }
            fonts[resource] = font
            if let object, dictionary["BaseFont"] != nil {
                known[object] = font
            }
        }
        return fonts
    }

    /// The highest character identifier a font can use (ISO 32000-1, Annex C), and so the most codes one range of a
    /// width table or of a character map can name.
    private static let highestCode = 0xFFFF

    /// A width table names codes `first` to `first + count - 1`. A file that names others is damaged, and filling a
    /// table for whatever it names would take all the memory there is.
    private static func checkCodes(from first: Int, count: Int) throws {
        guard first >= 0, first <= highestCode, count <= highestCode - first + 1 else {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a width table names a character code that is out of range")
        }
    }

    /// Reads a `/W` array: `c [w1 w2 ...]` gives consecutive codes from `c` their own
    /// widths, and `first last w` gives every code of the range one width.
    private static func compositeWidths(_ entries: [PDFReadValue], store: PDFReadObjects) throws -> [Int: Double] {
        var widths: [Int: Double] = [:]
        var index = 0
        while index + 1 < entries.count {
            guard let first = try store.resolve(entries[index]).integer("a /W array code") else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a /W array does not start an entry with a code")
            }
            let second = try store.resolve(entries[index + 1])
            if let list = second.array {
                try checkCodes(from: first, count: list.count)
                try store.budget.name(codes: list.count)
                for (offset, width) in list.enumerated() {
                    widths[first + offset] = try store.resolve(width).number
                }
                index += 2
            } else if let last = try second.integer("a /W array code"), index + 2 < entries.count, let width = try store.resolve(entries[index + 2]).number, first <= last {
                try checkCodes(from: first, count: 1)
                try checkCodes(from: last, count: 1)
                try store.budget.name(codes: last - first + 1)
                for code in first ... last {
                    widths[code] = width
                }
                index += 3
            } else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a /W array entry is neither a list nor a range")
            }
        }
        return widths
    }

    /// Reads the `bfchar` and `bfrange` sections of a `/ToUnicode` CMap.
    static func characterMap(_ bytes: [UInt8], budget: PDFReadObjects.Budget) throws -> [Int: String] {
        func code(_ value: PDFReadValue) -> Int? {
            // A code is one or two bytes; four is already more than any font here uses, and more would not fit.
            value.bytes.flatMap { $0.count <= 3 ? $0.reduce(0) { $0 << 8 | Int($1) } : nil }
        }
        // A target is a string of up to 512 bytes (ISO 32000-1, 9.10.3).
        func text(_ target: [UInt8]) throws -> String {
            guard target.count <= 512 else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a character map target is longer than 512 bytes")
            }
            return MarkdownPDF.Inspect.Reader.utf16BigEndian(target)
        }
        var map: [Int: String] = [:]
        var scanner = PDFReadScanner(bytes)
        while let operation = try scanner.nextOperation() {
            let operands = operation.operands
            switch operation.operator {
            case "endbfchar":
                for pair in stride(from: 0, to: operands.count - 1, by: 2) {
                    if let source = code(operands[pair]), let target = operands[pair + 1].bytes {
                        try budget.name(codes: 1)
                        map[source] = try text(target)
                    }
                }
            case "endbfrange":
                for triple in stride(from: 0, to: operands.count - 2, by: 3) {
                    guard let low = code(operands[triple]), let high = code(operands[triple + 1]), low <= high else {
                        continue
                    }
                    guard high - low <= highestCode else {
                        throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a character map range is out of range")
                    }
                    try budget.name(codes: high - low + 1)
                    if let targets = operands[triple + 2].array {
                        for (offset, target) in targets.enumerated() where low + offset <= high {
                            map[low + offset] = try target.bytes.map(text)
                        }
                    } else if let start = operands[triple + 2].bytes, start.count >= 2 {
                        guard start.count <= 512 else {
                            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a character map target is longer than 512 bytes")
                        }
                        // The last UTF-16 unit of the target counts up through the range.
                        let prefix = Array(start.dropLast(2))
                        let last = Int(start[start.count - 2]) << 8 | Int(start[start.count - 1])
                        for offset in 0 ... (high - low) {
                            let unit = last + offset
                            map[low + offset] = MarkdownPDF.Inspect.Reader.utf16BigEndian(prefix + [UInt8(unit >> 8 & 0xFF), UInt8(unit & 0xFF)])
                        }
                    }
                }
            default:
                continue
            }
        }
        return map
    }

    /// One open marked-content sequence: its replacement text, when it has one, and
    /// the index of the run that text was given out as, once it has been.
    private struct MarkedContent {
        var actualText: String?
        var run: Int?
        /// The index of the word the span's text became, when it is not white space.
        var word: Int?
        /// The text drawn inside, when the sequence is `/VisualOrder`.
        var visualOrder: PDFReadVisualOrder?
        /// The index of the span's text among the pieces of the `/VisualOrder` sequence around it.
        var piece: Int?
    }

    /// The part of the graphics state that says how text is shown; `q` keeps it and `Q` brings it back.
    private struct TextState {
        var font: Font?
        var fontSize = 0.0
        /// `Tc` and `Tw`: what is added after each character, and after each space.
        var characterSpacing = 0.0
        var wordSpacing = 0.0
        /// `Tz` as a factor.
        var scale = 1.0
        /// `TL`: how far `T*`, `'` and `"` go down.
        var leading = 0.0
    }

    /// The most states `q` keeps. A state is small, but a damaged file can hold as many `q` as bytes.
    private static let keptStates = 256

    /// One string of a `TJ`, with the number that stands before it.
    private typealias Piece = (move: Double, bytes: [UInt8])

    /// The text runs of a content stream, in drawing order, and the same text as
    /// words. Inside an `/ActualText` span the span's text stands in for what is
    /// drawn, once, where the span starts.
    static func text(in content: [UInt8], fonts: [String: Font]) throws -> (runs: [MarkdownPDF.Inspect.Reader.TextRun], words: [MarkdownPDF.Inspect.Reader.Word]) {
        var runs: [MarkdownPDF.Inspect.Reader.TextRun] = []
        var words = PDFReadWords()
        var state = TextState()
        var kept: [TextState] = []
        // The `q` beyond the limit: not kept, but counted, so that each `Q` still finds its own level.
        var notKept = 0
        var lineX = 0.0
        var lineY = 0.0
        // Where the next character goes. `Td` counts from the start of the line and not from here.
        var penX = 0.0
        var fontName = ""
        var marked: [MarkedContent] = []
        var scanner = PDFReadScanner(content)

        // Each string shown looks through the open sequences for a replacement text, so their number has a limit.
        func open(_ sequence: MarkedContent) throws {
            guard marked.count < 256 else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("marked content nests deeper than 256 levels")
            }
            marked.append(sequence)
        }

        // The characters of the strings with their places, and the pen moved past them: by the advance of each, the spacing after it, and the numbers of a `TJ`, which move it back
        // (ISO 32000-1, 9.4.4).
        // `width` goes from the first character to the end of the last, without the spacing after it.
        func place(_ pieces: [Piece], font: Font) -> (characters: [(text: String, x: Double, width: Double)], width: Double) {
            var placed: [(text: String, x: Double, width: Double)] = []
            // what lies between the characters; the advances are summed by themselves, before the size, so that the sum of a plain string is exact
            var between = 0.0
            var after = 0.0
            for piece in pieces {
                let move = piece.move * state.fontSize / 1000 * state.scale
                penX -= move
                after -= move
                for character in font.characters(for: piece.bytes, size: state.fontSize) {
                    if !placed.isEmpty {
                        between += after
                    }
                    placed.append((character.text, penX, character.width * state.scale))
                    after = (state.characterSpacing + (character.isSpace ? state.wordSpacing : 0)) * state.scale
                    penX += character.width * state.scale + after
                }
            }
            return (placed, max(0, font.width(of: pieces.flatMap(\.bytes), size: state.fontSize) * state.scale + between))
        }

        func show(_ pieces: [Piece]) {
            guard let font = state.font else {
                return
            }
            let fontSize = state.fontSize
            let from = penX
            let (characters, width) = place(pieces, font: font)
            let startX = characters.first?.x ?? from
            if let order = marked.lastIndex(where: { $0.visualOrder != nil }) {
                hold(characters, font: font, x: startX, width: width, order: order)
                return
            }
            if let span = marked.lastIndex(where: { $0.actualText != nil }) {
                if let run = marked[span].run {
                    // More of the same span: its run grows to the end of this string.
                    runs[run].width = max(runs[run].width, startX + width - runs[run].x)
                    if let word = marked[span].word {
                        words.extend(word, to: startX + width)
                    }
                } else if let text = marked[span].actualText {
                    marked[span].run = runs.count
                    marked[span].word = words.add(text, x: startX, y: lineY, width: width, fontSize: fontSize)
                    runs.append(MarkdownPDF.Inspect.Reader.TextRun(x: startX, y: lineY, width: width, fontSize: fontSize, fontName: font.name, text: text))
                }
                return
            }
            for character in characters {
                words.add(character.text, x: character.x, y: lineY, width: character.width, fontSize: fontSize)
            }
            runs.append(MarkdownPDF.Inspect.Reader.TextRun(x: startX, y: lineY, width: width, fontSize: fontSize, fontName: font.name, text: characters.map(\.text).joined()))
        }

        // Keeps a string of a `/VisualOrder` sequence until the sequence ends and its order is known.
        func hold(_ characters: [(text: String, x: Double, width: Double)], font: Font, x startX: Double, width: Double, order: Int) {
            let fontSize = state.fontSize
            fontName = font.name
            guard let span = marked.lastIndex(where: { $0.actualText != nil }), span > order else {
                for character in characters {
                    _ = marked[order].visualOrder?.add(.init(text: character.text, x: character.x, y: lineY, width: character.width, fontSize: fontSize))
                }
                return
            }
            if let piece = marked[span].piece {
                marked[order].visualOrder?.extend(piece, to: startX + width)
            } else if let text = marked[span].actualText {
                // The span's scalars are in the order they are drawn too.
                let read = String(String.UnicodeScalarView(text.unicodeScalars.reversed()))
                marked[span].piece = marked[order].visualOrder?.add(.init(text: read, x: startX, y: lineY, width: width, fontSize: fontSize))
                marked[span].run = runs.count
            }
        }

        // `T*`, and the first step of `'` and `"`.
        func nextLine() {
            lineY -= state.leading
            penX = lineX
        }

        while let operation = try scanner.nextOperation() {
            let operands = operation.operands
            switch operation.operator {
            case "BT":
                lineX = 0
                lineY = 0
                penX = 0
            case "q":
                if kept.count < keptStates {
                    kept.append(state)
                } else {
                    notKept += 1
                }
            case "Q":
                if notKept > 0 {
                    notKept -= 1
                } else {
                    state = kept.popLast() ?? state
                }
            case "Tc", "Tw", "Tz", "TL":
                guard operands.count == 1, let number = operands[0].number else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("\(operation.operator) without a number")
                }
                switch operation.operator {
                case "Tc": state.characterSpacing = number
                case "Tw": state.wordSpacing = number
                case "TL": state.leading = number
                default: state.scale = number / 100
                }
            case "Tf":
                guard operands.count == 2, let name = operands[0].name, let size = operands[1].number else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("Tf without a font and a size")
                }
                guard let selected = fonts[name] else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the font /\(name) is not in the page resources")
                }
                state.font = selected
                state.fontSize = size
            case "Td", "TD":
                guard operands.count == 2, let x = operands[0].number, let y = operands[1].number else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("Td without two numbers")
                }
                lineX += x
                lineY += y
                penX = lineX
                if operation.operator == "TD" {
                    state.leading = -y
                }
            case "Tm":
                guard operands.count == 6, let x = operands[4].number, let y = operands[5].number else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("Tm without six numbers")
                }
                lineX = x
                lineY = y
                penX = lineX
            case "Tj":
                guard let bytes = operands.first?.bytes else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("Tj without a string")
                }
                show([(0, bytes)])
            case "TJ":
                var pieces: [Piece] = []
                var move = 0.0
                for operand in operands.first?.array ?? [] {
                    if let bytes = operand.bytes {
                        pieces.append((move, bytes))
                        move = 0
                    } else {
                        move += operand.number ?? 0
                    }
                }
                show(pieces)
                // a number after the last string moves the pen too
                penX -= move * state.fontSize / 1000 * state.scale
            case "T*":
                nextLine()
            case "'":
                guard let bytes = operands.first?.bytes else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("' without a string")
                }
                nextLine()
                show([(0, bytes)])
            case "\"":
                guard operands.count == 3, let word = operands[0].number, let character = operands[1].number, let bytes = operands[2].bytes else {
                    throw MarkdownPDF.Inspect.Reader.ReadError.malformed("\" without two numbers and a string")
                }
                state.wordSpacing = word
                state.characterSpacing = character
                nextLine()
                show([(0, bytes)])
            case "BMC":
                try open(MarkedContent(visualOrder: operands.last?.name == "VisualOrder" ? PDFReadVisualOrder() : nil))
            case "BDC":
                let text = operands.last?.dictionary?["ActualText"]?.bytes.map(MarkdownPDF.Inspect.Reader.textString)
                try open(MarkedContent(actualText: text))
            case "EMC":
                let closed = marked.popLast()
                if let order = closed?.visualOrder, let whole = order.whole {
                    order.add(to: &words)
                    runs.append(MarkdownPDF.Inspect.Reader.TextRun(x: whole.x, y: whole.y, width: whole.width, fontSize: whole.fontSize, fontName: fontName, text: whole.text))
                } else if let closed, closed.run == nil, let text = closed.actualText, !text.isEmpty, let font = state.font {
                    // A span that showed no text of its own still stands for its text.
                    runs.append(MarkdownPDF.Inspect.Reader.TextRun(x: penX, y: lineY, width: 0, fontSize: state.fontSize, fontName: font.name, text: text))
                }
            default:
                continue
            }
        }
        // Its text waits for the end of the sequence, so without one it would be lost without a word.
        if marked.contains(where: { $0.visualOrder != nil }) {
            throw MarkdownPDF.Inspect.Reader.ReadError.malformed("a /VisualOrder sequence does not end")
        }
        return (runs, words.words)
    }
}
