import MarkdownPDFNamespace

extension MarkdownPDF.Code {
    /// What the lexer knows of a language.
    struct Language: Equatable {
        /// How a source is read.
        enum Form {
            /// Words, numbers, quotes and comments.
            case common
            case shell
            /// A session: a command behind each prompt, and what it printed.
            case console
            case json
            case yaml
            /// Lines of a key and a value, under headings in square brackets.
            case settings
            case css
            case markup
            case markdown
            case difference
        }

        struct Comment: Equatable {
            var open: String
            var close: String
            var nests = false
        }

        struct Quote: Equatable {
            var mark: UInt8
            var spansLines = false
            var escapes = true
            /// Three marks begin a text of several lines.
            var triples = false
            /// The mark holds one character, as in C.
            var isCharacter = false
            /// The text may hold code, see ``Language/insertion``.
            var inserts = false
        }

        /// The signs around code in a quoted text: `\(...)` or `${...}`, and whether a name alone may follow the first, `$name`.
        struct Insertion: Equatable {
            var first: UInt8
            var open: UInt8
            var close: UInt8
            var takesNames = false
        }

        var form = Form.common
        var keywords: Set<String> = []
        /// Keywords that are names as well: they count where another word follows.
        var contextualKeywords: Set<String> = []
        var accessors: Set<String> = []
        var types: Set<String> = []
        var literals: Set<String> = []
        var wordsAfterDot: Set<String> = []
        var lineComments: [String] = []
        var blockComments: [Comment] = []
        var quotes = [Quote(mark: UInt8(ascii: "\"")), Quote(mark: UInt8(ascii: "'"))]
        var insertion: Insertion?
        /// Letters that may stand right before a quote: `@"..."`, `f"..."`.
        var stringPrefixes: Set<UInt8> = []
        /// Signs that begin a word, and what the word is then.
        var markedWords: [UInt8: Kind] = [:]
        /// Characters of a word beside letters, digits and the low line.
        var wordCharacters: Set<UInt8> = []
        var directivesBeginLines = false
        var capitalsAreTypes = false
        var ignoresCase = false
        var hasLabels = false
        var hasRawStrings = false
        /// Elements of a page between the code, as in JSX.
        var hasElements = false
        /// Names between back ticks, which make a name of a keyword.
        var hasQuotedNames = false
    }
}
