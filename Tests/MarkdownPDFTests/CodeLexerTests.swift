import Foundation
@testable import MarkdownPDF
@testable import MarkdownPDFCode
import Testing

/// The pieces a source is cut into, by hand for each language.
@Suite("The kinds of source code")
struct CodeLexerTests {
    typealias Kind = MarkdownPDF.Code.Kind

    static func pieces(_ source: String, _ language: String) throws -> [(text: String, kind: Kind)] {
        let language = try #require(MarkdownPDF.Code.Language(hint: language))
        let bytes = Array(source.utf8)
        return MarkdownPDF.Code.Lexer.pieces(of: source, in: language).map { (String(decoding: bytes[$0.range], as: UTF8.self), $0.kind) }
    }

    /// The texts of one kind, in their order.
    private func texts(_ source: String, _ language: String, _ kind: Kind) throws -> [String] {
        try Self.pieces(source, language).filter { $0.kind == kind }.map(\.text)
    }

    @Test("keywords", arguments: [
        ("swift", "public struct A: some View { let a = try await b() }", ["public", "struct", "some", "let", "try", "await"]),
        ("swift", "var a: Int { get async throws { 1 } set { b.set(1) } }", ["var", "get", "async", "throws", "set"]),
        ("swift", "var a: Int { didSet(old) { } willSet ( b ) { } set(new) { } }; set(a); set.insert(1); get(a) { }; offset(a) { }", ["var", "didSet", "set"]),
        ("swift", "lazy override func f(in a: B, for: C) { x.default; .init(in: 1); open(a); let package = P() }", ["lazy", "override", "func", "init", "let"]),
        ("swift", "switch a { case .in: break\ndefault: return `default` }", ["switch", "case", "break", "default", "return"]),
        ("swift", "switch a { case is B, is C: f(is: 1) }; func f(is value: Int, in _: C) {}", ["switch", "case", "is", "is", "func"]),
        ("objc", "@interface A : NSObject\n@property (nonatomic, strong) id b;\n@end", ["@interface", "@property", "nonatomic", "strong", "@end"]),
        ("c++", "template <typename T> constexpr auto f() { return 1; }", ["template", "typename", "constexpr", "auto", "return"]),
        ("tsx", "export const A = () => <b>{x.from}</b>; type C = string", ["export", "const", "b", "b", "type"]),
        ("sh", "if [ -f a ]; then echo if; fi\nfor x in a in; do cd in; done", ["if", "then", "echo", "fi", "for", "in", "do", "cd", "done"]),
        ("sql", "Select a FROM b -- from", ["Select", "FROM"]),
        ("python", "async def f(): return None", ["async", "def", "return"]),
        ("latex", "\\section{A} % b", ["\\section"]),
        ("ruby", "def call(a) # b\nend", ["def", "end"]),
        ("perl", "my $value = 1 # if", ["my"]),
        ("r", "if (TRUE) a # for", ["if"]),
        ("makefile", "include file.mk # b", ["include"]),
        ("dockerfile", "FROM swift:latest # b", ["FROM"]),
        ("lisp", "(defun value () ; b", ["defun"]),
        ("lua", "local value = 1 -- b", ["local"]),
        ("haskell", "module Main where -- b", ["module", "where"]),
        ("ada", "procedure Main is -- b", ["procedure", "is"]),
        ("erlang", "case Value of % b", ["case", "of"]),
        ("vb", "Dim value As String ' if", ["Dim", "As"]),
        ("pascal", "begin (* block\nend *) var a := 1; end", ["begin", "var", "end"]),
        ("java", "public final class A extends B { }", ["public", "final", "class", "extends"]),
        ("kotlin", "data class A(val b: Int)", ["data", "class", "val"]),
        ("csharp", "public sealed class A { get; }", ["public", "sealed", "class"]),
        ("go", "func main() { defer f() }", ["func", "defer"]),
        ("rust", "pub fn f() -> Self { match a {} }", ["pub", "fn", "Self", "match"]),
        ("cmake", "if(A) # b\nendif()", ["if", "endif"]),
        ("metal", "kernel void f(device float4 *a [[buffer(0)]]) {}", ["kernel", "device"]),
        ("html", "<a href=\"b\">for</a>", ["a", "a"]),
        ("css", "@media print { a { color: red } }", ["@media"]),
        ("markdown", "# A\n\nfor `b`", ["# A"]),
    ])
    func keywords(_ language: String, _ source: String, _ expected: [String]) throws {
        #expect(try texts(source, language, .keyword) == expected)
    }

    @Test("quoted texts", arguments: [
        ("swift", #"f("a \(g("b", c)) d") + "e""#, [#""a "#, #" d""#, #""e""#]),
        ("swift", #""\(a)\(b) c \\(d) \("e")""#, [#"""#, #" c \\(d) "#, #"""#]),
        ("swift", "\"\"\"\na \\(b\n) c \\(d\n\"\"\"", ["\"\"\"\na ", " c \\(d\n\"\"\""]),
        ("swift", "let a = \"\"\"\nb \"c\" \\(\"\"\")\nd\n\"\"\"", ["\"\"\"\nb \"c\" \\(\"\"\"", "\"\"\""]),
        ("swift", ##"#"a "b" \(c)"# + #/d/#"##, [##"#"a "b" \(c)"#"##]),
        ("swift", "let a = \"b\nlet c = 1", []),
        ("c", "char a = 'b', c = '\\n', *d = \"e\\\"f\"; // don't", ["'b'", "'\\n'", "\"e\\\"f\""]),
        ("c", "#include <stdio.h>\n#if a < b", ["<stdio.h>"]),
        ("rust", "fn f<'a>(b: &'a str) { 'c' }", ["'c'"]),
        ("js", "`a ${b(\"c\")} d\ne` + 'f'", ["`a ", " d\ne`", "'f'"]),
        ("sh", "echo \"a $(b \"c\") d\" 'e\nf' it\\'s", ["\"a ", " d\"", "'e\nf'"]),
        ("sh", "echo \"a $b-${c:-d}e \\$f $\" '$g'", ["\"a ", "-", "e \\$f $\"", "'$g'"]),
        ("kotlin", "\"a $b ${c.d()} $\"", ["\"a ", " ", " $\""]),
        ("sh", "cat <<'A' > b\n$c if\nA\nif", ["'A'", "$c if\nA"]),
        ("python", "f\"a\" + '''b\nc'''", ["f\"a\"", "'''b\nc'''"]),
        ("yaml", "a: b c # d\ne: |\n  f: g\n  h\ni: 'j'", ["b c", "  f: g".trimmingCharacters(in: .whitespaces), "h", "'j'"]),
        ("markdown", "a `b` ``c`d`` `e", ["`b`", "``c`d``"]),
    ])
    func strings(_ language: String, _ source: String, _ expected: [String]) throws {
        #expect(try texts(source, language, .string) == expected)
    }

    @Test("comments", arguments: [
        ("swift", "a /* b /* c */ d */ e // f", ["/* b /* c */ d */", "// f"]),
        ("c", "a /* b /* c */ d */ e", ["/* b /* c */"]),
        ("swift", "a /* b", ["/* b"]),
        ("sh", "a#b # c ${d#e}\n# f", ["# c ${d#e}", "# f"]),
        ("yaml", "a: b#c # d", ["# d"]),
        ("html", "<!-- a\nb --><c/>", ["<!-- a\nb -->"]),
        ("css", "a { /* b */ c: url(http://d) }", ["/* b */"]),
        ("lua", "--[[ a\nb ]] c -- d", ["--[[ a\nb ]]", "-- d"]),
        ("vb", "Dim a ' b", ["' b"]),
        ("pascal", "begin (* a *) { b } end", ["(* a *)", "{ b }"]),
        ("lisp", "#| a |# (defun b ()) ; c", ["#| a |#", "; c"]),
        ("toml", "a = \"#b\" # c", ["# c"]),
    ])
    func comments(_ language: String, _ source: String, _ expected: [String]) throws {
        #expect(try texts(source, language, .comment) == expected)
    }

    @Test("numbers", arguments: [
        ("swift", "0..<18 + 1.5e-2 + 0x2A + 1_000 + a1 + 1+2", ["0", "18", "1.5e-2", "0x2A", "1_000", "1", "2"]),
        ("c++", "1'000 + .5f + 10UL", ["1'000", ".5f", "10UL"]),
        ("json", "[-1, 2.5E+3]", ["-1", "2.5E+3"]),
        ("yaml", "a: 12\nb: 2026-12-17\nc: 1.5", ["12", "1.5"]),
        ("css", "a { b: 1.5em -2px 50% #fff }", ["1.5em", "-2px", "50%", "#fff"]),
    ])
    func numbers(_ language: String, _ source: String, _ expected: [String]) throws {
        #expect(try texts(source, language, .number) == expected)
    }

    @Test("other kinds", arguments: [
        ("swift", "@MainActor @objc(a) #if DEBUG\n#expect(b)", Kind.attribute, ["@MainActor", "@objc", "#if", "#expect"]),
        ("swift", "Array<Int>().map(f)", .type, ["Array", "Int"]),
        ("swift", "Array<Int>().map(f)", .function, ["map"]),
        ("swift", "BearerTokenAuthenticationMiddleware(initialToken: a)", .type, ["BearerTokenAuthenticationMiddleware"]),
        ("swift", "a = true ?? nil", .literal, ["true", "nil"]),
        ("json", "{\"a\": \"b\", \"c\" : null}", .property, ["\"a\"", "\"c\""]),
        ("json", "{\"a\": null}", .literal, ["null"]),
        ("yaml", "- a: 1\n  \"b c\": {d: 2}\nhttp://e: f", .property, ["a", "\"b c\"", "d", "http://e"]),
        ("html", "<a href=\"b\" hidden>&amp; & c</a>", .property, ["href", "hidden"]),
        ("html", "<a>&amp; & c</a>", .literal, ["&amp;"]),
        ("html", "<style>a { b: c }</style>", .property, ["b"]),
        ("html", "<script>const a = 1</script>", .keyword, ["script", "const", "script"]),
        ("css", "a:hover, .b { --c: d; color : var(--c) }", .property, ["--c", "color", "--c"]),
        ("css", "a .b, #c { d: e }", .type, ["a", ".b", "#c"]),
        ("sh", "A=1 git commit -m $B ${C:-d} | sort", .function, ["git", "sort"]),
        ("sh", "A=1 git commit -m $B ${C:-d}", .property, ["A", "$B", "${C:-d}"]),
        ("sh", "git commit -m --all a-b", .attribute, ["-m", "--all"]),
        ("toml", "[a.b]\nc = 1", .type, ["[a.b]"]),
        ("toml", "[a.b]\nc = 1", .property, ["c"]),
        ("diff", "--- a\n+++ b\n@@ -1 +1 @@\n-c\n+d\n e", .inserted, ["+d"]),
        ("diff", "--- a\n+++ b\n@@ -1 +1 @@\n-c\n+d\n e", .deleted, ["-c"]),
        ("markdown", "[a](b) ![c](d)", .property, ["b", "d"]),
        (
            "tsx",
            "return <h2 className=\"a\" b={c ? <i/> : \"if\"}>for {d.map(e => <B.C key={e}>{e}</B.C>)} if</h2>; if (a <b) f<T>(c)",
            .keyword,
            ["return", "h2", "i", "B.C", "B.C", "h2", "if"]
        ),
        ("jsx", "return <h2 className=\"a\" b-c={d}>for</h2>", .property, ["className", "b-c"]),
        ("jsx", "const a = <><b>don't</b> \"c</>; const d = 'e'", .string, ["'e'"]),
        ("tsx", "const f = <T,>(a: T) => a; const g = <T extends B>(a: T) => a; return g", .keyword, ["const", "const", "extends", "return"]),
        ("ts", "const a = <string>b; return <T>(c: T) => c", .type, ["string", "T", "T"]),
    ])
    func others(_ language: String, _ source: String, _ kind: Kind, _ expected: [String]) throws {
        #expect(try texts(source, language, kind) == expected)
    }

    @Test("in a session only the commands are code")
    func console() throws {
        let source = "$ git log \\\n  -1\nif true 1 \"a\"\nana@mac ~ % ls -l\ntotal 8"
        let pieces = try Self.pieces(source, "console")
        #expect(pieces.filter { $0.kind == .comment }.map(\.text) == ["$ ", "ana@mac ~ % "])
        #expect(pieces.filter { $0.kind == .function }.map(\.text) == ["git", "ls"])
        #expect(pieces.filter { $0.kind == .attribute }.map(\.text) == ["-1", "-l"])
        #expect(pieces.contains { $0.text.contains("if true 1 \"a\"") && $0.kind == .text })
    }

    @Test("a language is known by its names only", arguments: [
        ("swift", true), ("Swift title=A", true), ("{.swift}", true), (".swift", true), ("C++", true), ("objective-c", true), ("shell-session", true),
        ("text", false), ("llvm", false), ("", false), ("none", false), ("swiftly", false),
    ])
    func names(_ hint: String, _ isKnown: Bool) {
        #expect((MarkdownPDF.Code.Language(hint: hint) != nil) == isKnown)
        #expect(MarkdownPDF.Code.Language(hint: nil) == nil)
    }

    @Test("no name stands for two languages, and each has rules")
    func table() {
        let names = MarkdownPDF.Code.Language.names.flatMap(\.self)
        #expect(Set(names).count == names.count)
        for name in names {
            #expect(MarkdownPDF.Code.Language(hint: name) != nil, "\(name)")
        }
    }

    // MARK: What holds for every input

    /// Follows the pieces and says whether they are the source without a gap.
    static func covers(_ source: String, _ language: MarkdownPDF.Code.Language) -> Bool {
        var end = 0
        for piece in MarkdownPDF.Code.Lexer.pieces(of: source, in: language) {
            guard piece.range.lowerBound == end, !piece.range.isEmpty else {
                return false
            }
            end = piece.range.upperBound
        }
        return end == source.utf8.count
    }

    @Test("the pieces are the source, for broken code in every language", arguments: MarkdownPDF.Code.Language.names.map { $0[0] })
    func broken(_ name: String) throws {
        let language = try #require(MarkdownPDF.Code.Language(hint: name))
        var generator = Generator(state: 7)
        let parts = [
            "\"", "'", "`", "\"\"\"", "\\", "\\(", "${", "$(", "}", ")", "{", "(", "/*", "*/", "//", "#", "#\"", "\"#", "<!--", "-->", "<", ">", "</", "<<A", "\nA\n", "\n", " ",
            "\t", "@", "$", "%", ":", ": ", "- ", "| ", "|", "=", "a", "if", "in", "for", "get", "0", "1.", "e-", "0x", "\u{E9}", "\u{5D0}", "\u{1F468}\u{200D}\u{1F469}",
            "\u{301}",
            "\r\n",
            "[", "]", "<style>", "<script", "```", "$ ", "x@y % ", "--", "-", "+", "&", "&a;", "*", "_", ".", ",", ";", "\0",
        ]
        for _ in 0 ..< 400 {
            let source = (0 ..< Int.random(in: 0 ... 40, using: &generator)).map { _ in parts.randomElement(using: &generator) ?? "" }.joined()
            #expect(Self.covers(source, language), "\(name): \(source.debugDescription)")
        }
    }

    /// The processor time of this thread, so that other work on the machine does not count.
    @Test("the time grows with the length", arguments: MarkdownPDF.Code.Language.names.map { $0[0] })
    func time(_ name: String) throws {
        let language = try #require(MarkdownPDF.Code.Language(hint: name))
        _ = measured("a", language)
        for unit in [
            "\"",
            "'\\",
            "`",
            "#\"",
            "/*",
            "<<A ",
            "<<A\n",
            "\\(\"",
            "${\"",
            "<!--",
            "<a \"",
            "{",
            "a: ",
            "[](",
            "\"\"\"\n",
            "in ",
            "for(",
            "$(",
            "```\n",
            "- ",
            "(*",
            "``` ` ",
            "\\(",
            "${",
            "\"$a",
            "<a>",
            "<a b={",
            "=<a>{",
            "\"\"\"\\(",
        ] {
            let short = measured(String(repeating: unit, count: 2000), language)
            let long = measured(String(repeating: unit, count: 32000), language)
            // Sixteen times the input: sixteen times the time, and 256 for a square. The floor keeps the clock out of it.
            #expect(long < max(short * 64, 0.02), "\(name) \(unit.debugDescription): \(short) and \(long) seconds")
        }
    }

    private func measured(_ source: String, _ language: MarkdownPDF.Code.Language) -> Double {
        (0 ..< 3).map { _ in
            let start = Self.processorTime()
            _ = MarkdownPDF.Code.Lexer.pieces(of: source, in: language)
            return Self.processorTime() - start
        }.min() ?? 0
    }

    private static func processorTime() -> Double {
        var time = timespec()
        clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
        return Double(time.tv_sec) + Double(time.tv_nsec) / 1e9
    }

    private struct Generator: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var value = state
            value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
            value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
            return value ^ (value >> 31)
        }
    }
}
