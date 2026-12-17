import MarkdownPDFNamespace

extension MarkdownPDF.Code {
    /// Cuts a source into pieces.
    ///
    /// The pieces follow each other without a gap, so together they are the source, byte for byte, whatever it holds. Every rule looks at ASCII
    /// characters only; a byte of another character belongs to a name or to a text, so no character is ever cut.
    ///
    /// The time grows with the length of the source. A search that may run to the end and find nothing is made once: what it did not find is
    /// remembered (``missing``).
    struct Lexer {
        let bytes: [UInt8]
        let language: Language
        private(set) var pieces: [Piece] = []
        private(set) var cursor = 0
        /// The last byte before the cursor that is not a blank, 0 at the start.
        private(set) var previous: UInt8 = 0
        /// The line end up to which a quote has no partner, by the quote.
        var unpaired: [UInt8: Int] = [:]
        /// The closing marks that do not come any more.
        var missing: Set<String> = []

        static func pieces(of source: String, in language: Language) -> [Piece] {
            var lexer = Lexer(bytes: Array(source.utf8), language: language)
            lexer.run()
            return lexer.pieces
        }

        init(bytes: [UInt8], language: Language) {
            self.bytes = bytes
            self.language = language
        }

        private mutating func run() {
            switch language.form {
            case .common: language.hasElements ? lexScript() : lexCommon(to: bytes.count)
            case .shell: lexShell(to: bytes.count)
            case .console: lexConsole()
            case .json: lexJSON()
            case .yaml: lexYAML()
            case .settings: lexSettings()
            case .css: lexCSS(to: bytes.count)
            case .markup: lexMarkup()
            case .markdown: lexMarkdown()
            case .difference: lexDifference()
            }
            emit(.text, to: bytes.count)
        }

        /// Makes a piece from the cursor to `end`, or lengthens the last one when it is of the same kind.
        mutating func emit(_ kind: Kind, to end: Int) {
            let end = min(end, bytes.count)
            guard end > cursor else {
                return
            }
            if let last = pieces.last, last.kind == kind {
                pieces[pieces.count - 1].range = last.range.lowerBound ..< end
            } else {
                pieces.append(Piece(range: cursor ..< end, kind: kind))
            }
            if !bytes[end - 1].isBlank {
                previous = bytes[end - 1]
            }
            cursor = end
        }

        // MARK: Looking

        subscript(index: Int) -> UInt8 {
            index >= 0 && index < bytes.count ? bytes[index] : 0
        }

        func starts(with text: String, at index: Int) -> Bool {
            let text = text.utf8
            return index >= 0 && index + text.count <= bytes.count && bytes[index ..< index + text.count].elementsEqual(text)
        }

        func text(_ range: Range<Int>) -> String {
            String(decoding: bytes[range], as: UTF8.self)
        }

        func end(from start: Int, while holds: (UInt8) -> Bool) -> Int {
            var index = start
            while index < bytes.count, holds(bytes[index]) {
                index += 1
            }
            return index
        }

        func lineEnd(from start: Int) -> Int {
            end(from: start) { $0 != .newline }
        }

        func wordEnd(from start: Int) -> Int {
            end(from: start) { $0.isWord }
        }

        func blankEnd(from start: Int) -> Int {
            end(from: start) { $0.isBlank }
        }

        func spaceEnd(from start: Int) -> Int {
            end(from: start) { $0 == .space || $0 == .tab }
        }

        /// The end of the first `mark` from `start` on, or nil when there is none.
        mutating func end(of mark: String, from start: Int) -> Int? {
            guard !missing.contains(mark), let first = mark.utf8.first else {
                return nil
            }
            var index = start
            while index < bytes.count {
                if bytes[index] == first, starts(with: mark, at: index) {
                    return index + mark.utf8.count
                }
                index += 1
            }
            missing.insert(mark)
            return nil
        }
    }
}

extension UInt8 {
    static let newline = UInt8(ascii: "\n")
    static let space = UInt8(ascii: " ")
    static let tab = UInt8(ascii: "\t")
    static let backslash = UInt8(ascii: "\\")
    static let dot = UInt8(ascii: ".")
    static let hash = UInt8(ascii: "#")

    var isBlank: Bool {
        self == .space || self == .tab || self == .newline || self == UInt8(ascii: "\r")
    }

    var isDigit: Bool {
        self >= UInt8(ascii: "0") && self <= UInt8(ascii: "9")
    }

    var isCapital: Bool {
        self >= UInt8(ascii: "A") && self <= UInt8(ascii: "Z")
    }

    /// A letter, or a byte of a character outside ASCII.
    var isLetter: Bool {
        isCapital || self >= UInt8(ascii: "a") && self <= UInt8(ascii: "z") || self >= 0x80
    }

    var isWordStart: Bool {
        isLetter || self == UInt8(ascii: "_")
    }

    var isWord: Bool {
        isWordStart || isDigit
    }

    var isHexDigit: Bool {
        isDigit || self >= UInt8(ascii: "a") && self <= UInt8(ascii: "f") || self >= UInt8(ascii: "A") && self <= UInt8(ascii: "F")
    }

    func isOne(of characters: StaticString) -> Bool {
        characters.withUTF8Buffer { $0.contains(self) }
    }
}
