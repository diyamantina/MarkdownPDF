import Foundation
@testable import MarkdownPDF
@testable import MarkdownPDFCode
import Testing

/// Coloured code on the page: the letters, their places and their colours.
@Suite("Source code in colour")
struct CodeColourTests {
    private static let swift = """
    /// Adds the token to every request.
    func f(_ a: [String: Int], in b: Set<_>) async throws -> String? {
    \tlet (_, x) = (1, 0x2A) // \u{E9}t\u{E9}, e\u{301} \u{5D0}
        return try await b.map { _ in "a \\(x) aVeryLongTextThatDoesNotFitOnOneLineOfThePageAndIsBrokenSomewhereInTheMiddleOfItself \\(a)" }
    }
    """

    private func render(_ markdown: String, _ colours: MarkdownPDF.Render.Options.CodeSyntaxHighlighting, _ change: (inout MarkdownPDF.Render.Options) -> Void = { _ in
    }) throws -> MarkdownPDF.Inspect.Reader {
        var options = MarkdownPDF.Render.Options(codeSyntaxHighlighting: colours)
        change(&options)
        return try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
    }

    @Test("colour is on when nothing is said")
    func standard() throws {
        let markdown = "```swift\n\(Self.swift)\n```"
        let standard = try MarkdownPDF.Render.Engine().render(markdown: markdown)
        #expect(try standard == MarkdownPDF.Render.Engine(options: .init(codeSyntaxHighlighting: .enabled)).render(markdown: markdown))
        #expect(try standard != MarkdownPDF.Render.Engine(options: .init(codeSyntaxHighlighting: .disabled)).render(markdown: markdown))
    }

    private struct Letter {
        var name: String
        var x: Double
        var y: Double
    }

    /// Every letter of a page with its place, one after the other, however the text is cut into runs. Blanks are left out: a run may carry them or not.
    private func letters(_ reader: MarkdownPDF.Inspect.Reader) -> [Letter] {
        reader.pages.enumerated().flatMap { index, page in
            page.runs.flatMap { run -> [Letter] in
                let advance = run.text.isEmpty ? 0 : run.width / Double(run.text.unicodeScalars.count)
                return run.text.unicodeScalars.enumerated().compactMap { place, scalar in
                    scalar == " " ? nil : Letter(name: "\(index) \(scalar)", x: run.x + Double(place) * advance, y: run.y)
                }
            }
        }
    }

    @Test("each letter stands where it stands without colour, in the text as it was written", arguments: [false, true])
    func places(_ isTagged: Bool) throws {
        let long = (0 ..< 40).map { _ in Self.swift }.joined(separator: "\n\n")
        for markdown in ["```swift\n\(Self.swift)\n```", "```swift\n\(long)\n```\n\nEnd.", "- a\n\n  > ```swift\n  > \(Self.swift.replacing("\n", with: "\n  > "))\n  > ```"] {
            let plain = try render(markdown, .disabled) { $0.taggedPDF = isTagged ? .enabled : .disabled }
            let coloured = try render(markdown, .enabled) { $0.taggedPDF = isTagged ? .enabled : .disabled }
            let (here, there) = (letters(coloured), letters(plain))
            try #require(here.map(\.name) == there.map(\.name))
            // A place is written with three decimals, and the width of a letter in a file in whole thousandths of the size: half a thousandth of 9.9 points
            // for each letter before this one in its run, which are fewer than a line of 100.
            let moved = zip(here, there).filter { abs($0.x - $1.x) > 0.002 + 0.0005 * 9.9 * 100 || $0.y != $1.y }
            #expect(moved.isEmpty, "\(moved.prefix(3))")
            #expect(coloured.pages.map(\.text) == plain.pages.map(\.text))
            #expect(coloured.pageCount == plain.pageCount)
        }
    }

    @Test("a low line alone is never a piece of its own: the reader of macOS would break the copied line there")
    func lowLine() throws {
        let code = "func f(_ a: Int) {}\nlet (_, x) = y\ncase .a(_, _): break\nlet k: Array<_> = [_]"
        let runs = try render("```swift\n\(code)\n```", .enabled).pages.flatMap(\.runs).map { $0.text.trimmingCharacters(in: .whitespaces) }
        #expect(runs.contains { $0.contains("_") })
        #expect(!runs.contains("_"))
    }

    @Test("a block without a language, or with an unknown one, is drawn as before", arguments: ["", "text", "llvm", "nonsense"])
    func unknown(_ name: String) throws {
        let markdown = "```\(name)\n\(Self.swift)\n```"
        let plain = try MarkdownPDF.Render.Engine(options: .init(codeSyntaxHighlighting: .disabled)).render(markdown: markdown)
        #expect(try MarkdownPDF.Render.Engine(options: .init(codeSyntaxHighlighting: .enabled)).render(markdown: markdown) == plain)
    }

    @Test("keywords are heavier and comments slanted, and the next text is neither")
    func lettering() throws {
        let pdf = try String(decoding: MarkdownPDF.Render.Engine().render(markdown: "```swift\nlet a // b\n```\n\nc"), as: UTF8.self)
        let texts = pdf.split(separator: "BT").dropFirst()
        #expect(try #require(texts.first { $0.contains("(let ") }).contains("2 Tr"))
        #expect(try #require(texts.first { $0.contains("(let ") }).contains("0 Tr"))
        #expect(try #require(texts.first { $0.contains("(// ") }).contains("1 0 0.213 1 "))
        for plain in ["(a ", "(c)"] {
            let text = try #require(texts.first { $0.contains(plain) })
            #expect(!text.prefix(80).contains("Tr"))
            #expect(!text.prefix(80).contains("Tm"))
        }
    }

    // MARK: Contrast

    /// The contrast of WCAG 2.2, 1.4.3.
    private func contrast(_ a: MarkdownPDF.Style.Color, _ b: MarkdownPDF.Style.Color) -> Double {
        func light(_ color: MarkdownPDF.Style.Color) -> Double {
            func part(_ value: Double) -> Double {
                value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * part(color.red) + 0.7152 * part(color.green) + 0.0722 * part(color.blue)
        }
        return (max(light(a), light(b)) + 0.05) / (min(light(a), light(b)) + 0.05)
    }

    @Test("every kind has a contrast of 4.5 to 1 on the ground of code, and on white paper in the themes for paper", arguments: ["default", "dark", "print"])
    func contrast(_ name: String) {
        let theme: MarkdownPDF.Render.Options.Theme = name == "dark" ? .dark : name == "print" ? .print : .default
        let ground = theme.style(for: .codeBlock).backgroundColor ?? theme.pageBackground ?? .white
        for kind in MarkdownPDF.Code.Kind.allCases {
            let color = theme.codeSyntax.color(for: kind)
            let onCode = contrast(color, ground)
            #expect(onCode >= 4.5, "\(name) \(kind): \(onCode)")
            if name != "dark" {
                #expect(contrast(color, .white) >= 4.5, "\(name) \(kind)")
            }
        }
    }
}
