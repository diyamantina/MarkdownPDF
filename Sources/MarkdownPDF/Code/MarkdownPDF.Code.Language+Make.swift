import MarkdownPDFNamespace

/// The languages. Each names only what differs from the plain form.
extension MarkdownPDF.Code.Language {
    private static func words(_ text: String) -> Set<String> {
        Set(text.split(whereSeparator: \.isWhitespace).map(String.init))
    }

    private static let double = Quote(mark: UInt8(ascii: "\""))
    private static let single = Quote(mark: UInt8(ascii: "'"))
    private static let character = Quote(mark: UInt8(ascii: "'"), isCharacter: true)
    private static let starComment = Comment(open: "/*", close: "*/")

    static func make(_ name: String) -> Self {
        switch name {
        case "swift": swift
        case "bash": shell
        case "console": with(shell) { $0.form = .console }
        case "c", "cpp", "objective-c", "metal", "java", "kotlin", "csharp", "go", "rust", "javascript", "typescript", "tsx": cLike(name)
        case "css", "html", "json", "yaml", "toml", "ini", "markdown", "diff": data(name)
        default: other(name)
        }
    }

    private static func with(_ language: Self, _ change: (inout Self) -> Void) -> Self {
        var language = language
        change(&language)
        return language
    }

    private static let swift = Self(
        keywords: words("""
        as associatedtype async await break case catch class continue default defer deinit do else enum extension fallthrough fileprivate for func guard
        if import in init inout internal is let mutating nonisolated nonmutating operator precedencegroup private protocol public repeat rethrows return
        self Self static struct subscript super switch throw throws try typealias var where while
        """),
        contextualKeywords: words("""
        actor any borrowing consuming convenience distributed dynamic each final indirect infix isolated lazy macro open optional override package postfix
        prefix required sending some unowned weak
        """),
        accessors: words("get set willSet didSet"),
        literals: words("true false nil"),
        wordsAfterDot: words("self init"),
        lineComments: ["//"],
        blockComments: [Comment(open: "/*", close: "*/", nests: true)],
        quotes: [Quote(mark: UInt8(ascii: "\""), triples: true, inserts: true)],
        insertion: Insertion(first: .backslash, open: UInt8(ascii: "("), close: UInt8(ascii: ")")),
        markedWords: [UInt8(ascii: "@"): .attribute, .hash: .attribute, UInt8(ascii: "$"): .identifier],
        capitalsAreTypes: true,
        hasLabels: true,
        hasRawStrings: true,
        hasQuotedNames: true,
    )

    private static let shell = Self(
        form: .shell,
        keywords: words("case do done elif else esac fi for function if in select then time until while"),
        contextualKeywords: words("alias break cd continue declare echo eval exec exit export local printf read readonly return set shift source trap unset"),
        lineComments: ["#"],
        quotes: [
            Quote(mark: UInt8(ascii: "\""), spansLines: true, inserts: true), Quote(mark: UInt8(ascii: "'"), spansLines: true, escapes: false),
        ],
        insertion: Insertion(first: UInt8(ascii: "$"), open: UInt8(ascii: "("), close: UInt8(ascii: ")"), takesNames: true),
    )

    private static let cWords = words("""
    auto break case const continue default do else enum extern for goto if inline register restrict return sizeof static struct switch typedef union
    volatile while
    """)
    private static let cTypes = words("""
    bool char double float int long short signed unsigned void size_t ssize_t ptrdiff_t intptr_t uintptr_t int8_t int16_t int32_t int64_t uint8_t uint16_t
    uint32_t uint64_t
    """)
    private static let cppWords = words("""
    catch class concept consteval constexpr constinit co_await co_return co_yield decltype delete explicit final friend mutable namespace new noexcept
    operator override private protected public requires static_assert static_cast const_cast dynamic_cast reinterpret_cast template this throw try typename
    using virtual
    """)

    private static func cLike(_ name: String) -> Self {
        var language = Self(
            literals: words("true false null"),
            wordsAfterDot: words("this class"),
            lineComments: ["//"],
            blockComments: [starComment],
            quotes: [double, character],
            capitalsAreTypes: true,
        )
        switch name {
        case "c", "cpp", "objective-c", "metal":
            language.keywords = cWords
            language.types = cTypes
            language.literals = words("true false NULL")
            language.markedWords = [.hash: .attribute]
            language.directivesBeginLines = true
            language.stringPrefixes = [UInt8(ascii: "L"), UInt8(ascii: "@")]
            if name != "c" {
                language.keywords.formUnion(name == "objective-c" ? [] : cppWords)
                language.literals.formUnion(["nullptr"])
            }
            if name == "objective-c" {
                language.keywords
                    .formUnion(
                        words("in self super __block __weak __strong __unsafe_unretained nonatomic atomic strong weak copy assign readonly readwrite retain nullable nonnull"),
                    )
                language.types.formUnion(words("id instancetype"))
                language.literals.formUnion(words("YES NO nil Nil"))
                language.markedWords[UInt8(ascii: "@")] = .keyword
            }
            if name == "metal" {
                language.keywords.formUnion(words("kernel vertex fragment compute device constant thread threadgroup uniform varying in out inout discard_fragment"))
                let scalars = ["float", "half", "int", "uint", "short", "ushort", "bool", "char", "uchar"]
                language.types.formUnion(scalars + scalars.flatMap { scalar in (2 ... 4).map { "\(scalar)\($0)" } })
                language.types.formUnion(words("half uint ushort uchar float2x2 float3x3 float4x4 vec2 vec3 vec4 mat2 mat3 mat4 sampler texture2d"))
            }
        case "java":
            language.keywords = words("""
            abstract assert break case catch class continue default do else enum extends final finally for if implements import instanceof interface native new
            package private protected public record return sealed static super switch synchronized this throw throws transient try var volatile while yield
            """)
            language.types = words("boolean byte char double float int long short void")
            language.quotes = [Quote(mark: UInt8(ascii: "\""), triples: true), character]
            language.markedWords = [UInt8(ascii: "@"): .attribute]
        case "kotlin":
            language.keywords = words("""
            abstract as break by catch class companion const continue crossinline data do else enum expect actual finally for fun if import in inline inner
            interface internal is lateinit noinline object open operator out override package private protected public reified return sealed super suspend this
            throw try typealias val var vararg when where while
            """)
            language.quotes = [Quote(mark: UInt8(ascii: "\""), triples: true, inserts: true), character]
            language.insertion = Insertion(first: UInt8(ascii: "$"), open: UInt8(ascii: "{"), close: UInt8(ascii: "}"), takesNames: true)
            language.markedWords = [UInt8(ascii: "@"): .attribute]
            language.hasQuotedNames = true
        case "csharp":
            language.keywords = words("""
            abstract as async await base break case catch checked class const continue default delegate do else enum event explicit extern finally fixed for
            foreach goto if implicit in interface internal is lock namespace new operator out override params partial private protected public readonly record
            ref return sealed sizeof stackalloc static struct switch this throw try typeof unchecked unsafe using var virtual volatile when where while yield
            """)
            language.types = words("bool byte char decimal double dynamic float int long object sbyte short string uint ulong ushort void")
            language.stringPrefixes = [UInt8(ascii: "$"), UInt8(ascii: "@")]
            language.markedWords = [.hash: .attribute]
            language.directivesBeginLines = true
        case "go":
            language.keywords = words("""
            break case chan const continue default defer else fallthrough for func go goto if import interface map package range return select struct switch type
            var
            """)
            language.types = words("""
            any bool byte comparable complex64 complex128 error float32 float64 int int8 int16 int32 int64 rune string uint uint8 uint16 uint32 uint64 uintptr
            """)
            language.literals = words("true false nil iota")
            language.quotes = [double, character, Quote(mark: UInt8(ascii: "`"), spansLines: true, escapes: false)]
        case "rust":
            language.keywords = words("""
            as async await break const continue crate dyn else enum extern fn for if impl in let loop match mod move mut pub ref return self Self static struct
            super trait type unsafe use where while
            """)
            language.types = words("bool char f32 f64 i8 i16 i32 i64 i128 isize str u8 u16 u32 u64 u128 usize")
            language.literals = words("true false")
            language.wordsAfterDot = words("await")
            language.blockComments = [Comment(open: "/*", close: "*/", nests: true)]
            language.quotes = [Quote(mark: UInt8(ascii: "\""), spansLines: true), character]
        default:
            language.keywords = words("""
            async await break case catch class const continue debugger default delete do else export extends finally for from function get if import in instanceof
            let new of return set static super switch this throw try typeof var void while with yield
            """)
            language.literals = words("true false null undefined NaN Infinity")
            language.wordsAfterDot = []
            language.quotes = [double, single, Quote(mark: UInt8(ascii: "`"), spansLines: true, inserts: true)]
            language.insertion = Insertion(first: UInt8(ascii: "$"), open: UInt8(ascii: "{"), close: UInt8(ascii: "}"))
            language.markedWords = [UInt8(ascii: "@"): .attribute]
            language.wordCharacters = [UInt8(ascii: "$")]
            // In TypeScript without elements "<" begins a type, and `<T>(a)` is no tag.
            language.hasElements = name != "typescript"
            if name != "javascript" {
                language
                    .contextualKeywords = words("abstract as asserts declare enum implements infer interface is keyof namespace private protected public readonly satisfies type")
                language.types = words("any bigint boolean never number object string symbol unknown")
            }
        }
        return language
    }

    private static func data(_ name: String) -> Self {
        switch name {
        case "css":
            Self(form: .css, lineComments: [], blockComments: [starComment])
        case "html":
            Self(
                form: .markup,
                blockComments: [Comment(open: "<!--", close: "-->")],
                quotes: [Quote(mark: double.mark, spansLines: true, escapes: false), Quote(mark: single.mark, spansLines: true, escapes: false)],
            )
        case "json":
            Self(form: .json, literals: words("true false null"), lineComments: ["//"], blockComments: [starComment])
        case "yaml":
            Self(form: .yaml, literals: words("true false null yes no on off True False Yes No On Off"), lineComments: ["#"], quotes: [
                Quote(mark: double.mark, spansLines: true), Quote(mark: single.mark, spansLines: true, escapes: false),
            ])
        case "toml":
            Self(form: .settings, literals: words("true false"), lineComments: ["#"], quotes: [
                Quote(mark: double.mark, triples: true), Quote(mark: single.mark, escapes: false, triples: true),
            ])
        case "ini":
            Self(form: .settings, literals: words("true false yes no on off"), lineComments: ["#", ";"], quotes: [double])
        case "markdown":
            Self(form: .markdown, blockComments: [Comment(open: "<!--", close: "-->")])
        default:
            Self(form: .difference)
        }
    }

    private static func other(_ name: String) -> Self {
        switch name {
        case "sql":
            Self(
                keywords: words("""
                add all alter and any as asc autoincrement begin between by cascade case check collate column commit conflict constraint create cross database default
                deferrable delete desc distinct do drop each else end escape except exists explain foreign from full glob group having if ignore in index inner insert
                intersect into is join key left like limit match natural not nothing of offset on or order outer over partition plan pragma primary query recursive
                references reindex rename replace returning right rollback row rowid savepoint select set table temp temporary then to transaction trigger union unique
                update using vacuum values view virtual when where window with without
                """),
                types: words("bigint blob boolean char date datetime decimal double float int integer json jsonb numeric real serial smallint text time timestamp uuid varchar"),
                literals: words("true false null"),
                lineComments: ["--"],
                blockComments: [starComment],
                quotes: [Quote(mark: single.mark, spansLines: true, escapes: false), Quote(mark: double.mark, escapes: false)],
                ignoresCase: true,
            )
        case "python":
            Self(
                keywords: words("""
                and as assert async await break class continue def del elif else except finally for from global if import in is lambda nonlocal not or pass raise
                return try while with yield
                """),
                contextualKeywords: words("match case type"),
                types: words("bool bytes dict float frozenset int list object set str tuple"),
                literals: words("True False None"),
                lineComments: ["#"],
                quotes: [Quote(mark: double.mark, triples: true), Quote(mark: single.mark, triples: true)],
                stringPrefixes: Set("fFrRbBuU".utf8),
                markedWords: [UInt8(ascii: "@"): .attribute],
                capitalsAreTypes: true,
            )
        case "ruby":
            Self(
                keywords: words("""
                alias and begin break case class def do else elsif end ensure for if in module next not or redo require rescue retry return self super then unless
                until when while yield
                """),
                literals: words("true false nil"),
                lineComments: ["#"],
                markedWords: [UInt8(ascii: "@"): .property, UInt8(ascii: "$"): .property],
                capitalsAreTypes: true,
            )
        case "perl":
            Self(
                keywords: words("else elsif for foreach if last local my next no our package redo require return sub unless until use while"),
                lineComments: ["#"],
                markedWords: [UInt8(ascii: "$"): .property, UInt8(ascii: "@"): .property],
            )
        case "r":
            Self(keywords: words("break else for function if in next repeat return while"), literals: words("TRUE FALSE NA NULL Inf NaN"), lineComments: ["#"])
        case "makefile":
            Self(
                keywords: words("define else endef endif export ifdef ifeq ifndef ifneq include override private unexport vpath"),
                lineComments: ["#"],
                wordCharacters: [UInt8(ascii: "-")],
            )
        case "cmake":
            Self(
                keywords: words("break continue else elseif endforeach endfunction endif endmacro endwhile foreach function if macro return while"),
                literals: words("ON OFF TRUE FALSE"),
                lineComments: ["#"],
                quotes: [Quote(mark: double.mark, spansLines: true)],
                ignoresCase: false,
            )
        case "dockerfile":
            Self(
                keywords: words("add arg as cmd copy entrypoint env expose from healthcheck label maintainer onbuild run shell stopsignal user volume workdir"),
                lineComments: ["#"],
                markedWords: [UInt8(ascii: "$"): .property],
                wordCharacters: [UInt8(ascii: "-")],
                ignoresCase: true,
            )
        case "pascal":
            Self(
                keywords: words("""
                and array begin case class const div do downto else end except finally for function if implementation interface mod nil not of or procedure program
                record repeat then to try type unit until uses var while with
                """),
                types: words("boolean byte char integer real string"),
                literals: words("true false"),
                lineComments: ["//"],
                blockComments: [Comment(open: "(*", close: "*)"), Comment(open: "{", close: "}")],
                quotes: [Quote(mark: single.mark, escapes: false)],
                ignoresCase: true,
            )
        case "lisp":
            Self(
                keywords: words("cond def define defmacro defn defun do fn if lambda let let* loop progn quote setf setq when unless"),
                literals: words("nil t true false"),
                lineComments: [";"],
                blockComments: [Comment(open: "#|", close: "|#")],
                quotes: [Quote(mark: double.mark, spansLines: true)],
                wordCharacters: Set("-*?!<>=".utf8),
            )
        case "lua":
            Self(
                keywords: words("and break do else elseif end for function goto if in local not or repeat return then until while"),
                literals: words("true false nil"),
                lineComments: ["--"],
                blockComments: [Comment(open: "--[[", close: "]]")],
            )
        case "haskell":
            Self(
                keywords: words("case class data default deriving do else if import in infix infixl infixr instance let module newtype of qualified then type where"),
                lineComments: ["--"],
                blockComments: [Comment(open: "{-", close: "-}", nests: true)],
                quotes: [double, character],
                wordCharacters: [UInt8(ascii: "'")],
                capitalsAreTypes: true,
            )
        case "ada":
            Self(
                keywords: words("""
                abort abs accept access all and array at begin body case constant declare delay delta digits do else elsif end entry exception exit for function
                generic if in is limited loop mod new not null of or others out package pragma private procedure raise range record rem renames return reverse select
                separate subtype tagged task then type until use when while with xor
                """),
                lineComments: ["--"],
                quotes: [double, character],
                ignoresCase: true,
            )
        case "erlang":
            Self(
                keywords: words("after and begin case catch end fun if not of or receive try when"),
                lineComments: ["%"],
                markedWords: [UInt8(ascii: "-"): .attribute],
                directivesBeginLines: true,
            )
        case "latex":
            Self(lineComments: ["%"], quotes: [], markedWords: [.backslash: .keyword])
        default:
            Self(
                keywords: words("""
                and as byref byval class dim do each else elseif end exit for function if in is loop module new next not of on or private property public return set
                sub then to until while with
                """),
                types: words("boolean double integer long object string"),
                literals: words("true false nothing"),
                lineComments: ["'"],
                quotes: [Quote(mark: double.mark, escapes: false)],
                ignoresCase: true,
            )
        }
    }
}
