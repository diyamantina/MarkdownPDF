import Foundation
@testable import MarkdownPDF
import Testing

/// Lists, quotes and notes in Hebrew or Arabic, read from the written page: the mark stands at the side the text begins at.
@Suite("Lists, quotes and notes from right to left")
struct RightToLeftListTests {
    private static let left = MarkdownPDF.Render.Options().margins.left
    private static let right = MarkdownPDF.Render.Options.PageSize.a4.width - MarkdownPDF.Render.Options().margins.right
    private static let page = MarkdownPDF.Render.Options.PageSize.a4.width

    private typealias Run = MarkdownPDF.Inspect.Reader.TextRun

    private func render(_ markdown: String, tagged: Bool = false) throws -> Data {
        let options = MarkdownPDF.Render.Options(embeddedFonts: .dejaVu, mathTypesetting: .enabled, taggedPDF: tagged ? .enabled : .disabled)
        return try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
    }

    private func lines(_ markdown: String) throws -> [[Run]] {
        let page = try #require(MarkdownPDF.Inspect.Reader(data: render(markdown)).pages.first)
        return Dictionary(grouping: page.runs.filter { !$0.text.isEmpty }) { Int($0.y.rounded()) }
            .sorted { $0.key > $1.key }.map { $0.value.sorted { $0.x < $1.x } }
    }

    private func drawn(_ line: [Run]) -> String {
        line.map(\.text).joined().trimmingCharacters(in: .whitespaces)
    }

    @Test("a bullet stands at the right of its text, 24 points from it")
    func bullet() throws {
        let line = try #require(lines("- \u{5D0}\u{5D1}").first)
        let mark = try #require(line.last)
        #expect(mark.text == "\u{2022}")
        #expect(abs(mark.x + mark.width - Self.right) < 0.01)
        let first = try #require(line.dropLast().last)
        #expect(first.text == "\u{5D0}")
        #expect(abs(first.x + first.width - (Self.right - 24)) < 0.01)
    }

    @Test("the full stop of a number stands at its left", arguments: [("1. \u{5D0}", "\u{5D0}.1"), ("12. \u{628}", "\u{628}.12")])
    func number(_ markdown: String, _ expected: String) throws {
        let line = try #require(lines(markdown).first)
        #expect(drawn(line) == expected)
        let last = try #require(line.last)
        #expect(abs(last.x + last.width - Self.right) < 0.01)
    }

    @Test("a list in Hebrew is the mirror of the same list in English", arguments: [
        ("- L", 1), ("1. L", 1), ("- L\n  - L\n    - L", 3), ("- L\n\n  1. L", 2), ("> L", 1), ("> - L", 1), ("- > L", 1),
    ])
    func mirrored(_ shape: String, _ count: Int) throws {
        // The bullet of an item that begins with a quote stands on a line of its own, above the quote.
        let english = try lines(shape.replacingOccurrences(of: "L", with: "a")).filter { $0.contains { $0.text.contains("a") } }
        let hebrew = try lines(shape.replacingOccurrences(of: "L", with: "\u{5D0}")).filter { $0.contains { $0.text.contains("\u{5D0}") } }
        #expect(english.count == count)
        #expect(hebrew.count == count)
        for (english, hebrew) in zip(english, hebrew) {
            let text = try #require(english.last { $0.text.contains("a") })
            let mirror = try #require(hebrew.first { $0.text.contains("\u{5D0}") })
            #expect(text.y == mirror.y)
            #expect(abs((text.x - Self.left) - (Self.right - mirror.x - mirror.width)) < 0.01, "\(shape)")
        }
    }

    @Test("one list has one side, that of its first letter")
    func side() throws {
        for (markdown, isRight) in [
            ("- \u{5D0}\n- a", true), ("- a\n- \u{5D0}", false), ("- 1\n- \u{5D0}", true), ("- **\u{5D0}** a", true), ("- `a`", false), ("- $a$ \u{5D0}", true),
            ("- ![a](b.png) \u{5D0}", true),
        ] {
            let marks = try lines(markdown).compactMap { $0.first { $0.text == "\u{2022}" } }
            #expect(!marks.isEmpty)
            #expect(marks.allSatisfy { ($0.x > Self.page / 2) == isRight }, "\(markdown)")
        }
    }

    @Test("the bar of a quote stands at the side its text begins at", arguments: [("> a", left + 3), ("> \u{5D0}", right - 3), ("- \u{5D0}\n\n  > \u{5D0}", right - 27)])
    func bar(_ markdown: String, _ expected: Double) throws {
        var theme = MarkdownPDF.Render.Options.Theme.default
        var quote = theme.style(for: .blockQuote)
        quote.borderColor = MarkdownPDF.Style.Color(red: 1, green: 0, blue: 0)
        theme.elements[.blockQuote] = quote
        let options = MarkdownPDF.Render.Options(embeddedFonts: .dejaVu, theme: theme)
        let content = try PDFInspector(MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)).streams.map(\.body).joined(separator: "\n")
        // `2 w 57 787.890 m 57 769.300 l S`
        let bars = content.split(separator: "\n").compactMap { line -> Double? in
            let parts: [Substring] = line.split(separator: " ")
            guard parts.count == 9, parts[1] == "w", parts[8] == "S" else { return nil }
            return Double(parts[2])
        }
        #expect(bars.count == 1)
        let x = try #require(bars.first)
        #expect(abs(x - expected) < 0.01)
    }

    @Test("the box of a task stands at the right, after the number when there is one", arguments: [("- [x] \u{5D0}", 0.0), ("1. [ ] \u{5D0}", 24.0)])
    func task(_ markdown: String, _ offset: Double) throws {
        let box = try #require(rectangles(markdown).first)
        #expect(abs(box.x + box.width / 2 - (Self.right - offset - 8)) < 0.01)
    }

    private func rectangles(_ markdown: String) throws -> [(x: Double, width: Double)] {
        let content = try PDFInspector(render(markdown)).streams.map(\.body).joined(separator: "\n")
        return content.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: " ")
            guard let index = parts.firstIndex(of: "re"), index >= 4, let x = Double(parts[index - 4]), let width = Double(parts[index - 2]) else {
                return nil
            }
            return (x, width)
        }
    }

    @Test("a note in Hebrew has its number at the right")
    func note() throws {
        let line = try #require(lines("a[^1]\n\n[^1]: \u{5D0}\u{5D1}").last)
        #expect(drawn(line) == "\u{5D1}\u{5D0}.1")
        let last = try #require(line.last)
        #expect(abs(last.x + last.width - Self.right) < 0.01)
    }

    @Test("what follows a list, a quote or a note begins where it did")
    func margins() throws {
        for markdown in ["- \u{5D0}\n\na", "> \u{5D0}\n\na", "- > \u{5D0}\n\na"] {
            let after = try #require(lines(markdown).last?.first)
            #expect(after.text == "a")
            #expect(abs(after.x - Self.left) < 0.01)
        }
    }

    @Test("a deep list keeps an inch for its text")
    func depth() throws {
        let deep = (0 ..< 40).map { String(repeating: "  ", count: $0) + "- \u{5D0}" }.joined(separator: "\n")
        let runs = try MarkdownPDF.Inspect.Reader(data: render(deep)).pages.flatMap(\.runs)
        // The space that ends a line hangs over its edge, as in text from left to right.
        let outside = runs.filter { $0.x < Self.left - 0.01 && !$0.text.allSatisfy(\.isWhitespace) }
        #expect(outside.isEmpty, "\(outside.map { ($0.text, $0.x) })")
        #expect(runs.count { $0.text.contains("\u{5D0}") } == 40)
    }

    @Test("a tagged list reads its mark before its text, and the number as it is written")
    func tagged() throws {
        let reader = try MarkdownPDF.Inspect.Reader(data: render("1. \u{5D0}\u{5D1}", tagged: true))
        #expect(reader.pages.first?.runs.map(\.text).joined().hasPrefix("1.") == true)
    }
}
