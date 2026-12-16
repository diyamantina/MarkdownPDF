import Foundation
@testable import MarkdownPDF
import MathTypeset
import Testing

/// Every inline formula of a tagged PDF is one `Formula` element that holds what the formula drew, whether it was drawn as text, as a box or
/// as both. The answer key is the library's linearizer for the alternative text, and the page's own marked content for what each element
/// holds: a mark is tagged with the type of its element (ISO 32000-1, 14.7.4).
@Suite("A formula holds its content")
struct PDFFormulaContentTests {
    private struct Document {
        var reader: MarkdownPDF.Inspect.Reader
        /// The content of each marked piece of the pages, by the type of its element.
        var marks: [(type: String, body: String)]
        var data: Data

        var formulas: [MarkdownPDF.Inspect.Reader.StructureElement] {
            reader.structure.flatMap(\.flattened).filter { $0.type == "Formula" }
        }

        func drawn(_ type: String) -> String {
            marks.filter { $0.type == type }.map(\.body).joined(separator: "\n")
        }
    }

    private func render(_ markdown: String) throws -> Document {
        let options = MarkdownPDF.Render.Options(mathTypesetting: .enabled, taggedPDF: .enabled)
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
        var marks: [(type: String, body: String)] = []
        for stream in PDFInspector(data).streams {
            var open: (type: String, body: [String], depth: Int)?
            for line in stream.body.components(separatedBy: "\n") {
                if line.hasSuffix("BDC") || line.hasSuffix("BMC") {
                    if open != nil {
                        open?.depth += 1
                    } else if line.contains("/MCID") {
                        open = (String(line.dropFirst().prefix { $0 != " " }), [], 0)
                    }
                } else if line == "EMC", let current = open {
                    if current.depth == 0 {
                        marks.append((current.type, current.body.joined(separator: "\n")))
                        open = nil
                    } else {
                        open?.depth -= 1
                    }
                } else {
                    open?.body.append(line)
                }
            }
        }
        #expect(MarkdownPDF.Inspect.Reader.structureIssues(in: data).isEmpty)
        return try Document(reader: MarkdownPDF.Inspect.Reader(data: data), marks: marks, data: data)
    }

    private static let sources = [
        // Drawn as text.
        "x + y",
        "x^2 + y_1",
        #"\alpha \le \beta"#,
        #"\begin{matrix} a & b \\ c & d \end{matrix}"#,
        // Drawn as a box.
        #"\frac{a}{b}"#,
        #"\sqrt{2}"#,
        // Both.
        #"x = \frac{a}{b}"#,
        #"\sqrt{a} + \sqrt{b}"#,
        // Brackets in the tall forms of the font, ready and joined.
        #"\left(\frac{1}{2}\right)"#,
        #"\begin{bmatrix} 1 \\ 2 \\ 3 \\ 4 \end{bmatrix}"#,
        #"\Big\{ x \Big\}"#,
    ]

    @Test("an inline formula is one Formula with the spoken form of the whole, holding what it drew", arguments: sources)
    func oneFormulaHoldsEverything(source: String) throws {
        let spoken = try MathTypeset.Syntax.Parser().parse(source).linearizedText
        let document = try render("Before $\(source)$ after.\n")

        #expect(document.formulas.map(\.alternateText) == [spoken])
        #expect(document.formulas.first?.children.isEmpty == true, "a Formula inside a Formula")
        #expect((document.formulas.first?.markedContentCount ?? 0) >= 1, "the Formula holds nothing")
        #expect(document.drawn("Formula").contains("Tj") || document.drawn("Formula").contains("TJ") || document.drawn("Formula").contains(" re"))
        // The paragraph keeps its words, and nothing but them.
        let words = document.drawn("P")
        #expect(words.contains("Before") && words.contains("after"), "\(words)")
        let shown = words.components(separatedBy: "\n").filter { $0.contains("Tj") || $0.contains("TJ") }
        let ofTheWords = ["Before", "after", "( )"]
        #expect(shown.allSatisfy { line in ofTheWords.contains { line.contains($0) } }, "the paragraph's own marks show \(shown)")
        #expect(words.contains(" re") == false, "a rule of the formula is in the paragraph's mark")
        #expect(document.reader.structure.flatMap(\.flattened).filter { $0.type == "P" }.count == 1)
        // The spoken form is also the text that stands for the formula's content.
        let element = PDFInspector(document.data).indirectObjects.first { $0.content.contains("/S /Formula") }
        #expect(element?.content.contains("/ActualText") == true)
    }

    @Test("a formula that wraps over lines stays one Formula, with a mark on each line")
    func formulaOverLines() throws {
        let source = (1 ... 60).map { "a_{\($0)}" }.joined(separator: " + ")
        let document = try render("Before $\(source)$ after.\n")

        #expect(document.formulas.count == 1)
        #expect((document.formulas.first?.markedContentCount ?? 0) >= 2)
    }

    @Test("formulas side by side are each their own element, in reading order")
    func neighbours() throws {
        let document = try render("$x$ $y$ and $x$\n")

        #expect(document.formulas.map(\.alternateText) == ["x", "y", "x"])
    }

    @Test("a formula inside a link stays one Formula")
    func insideALink() throws {
        let spoken = try MathTypeset.Syntax.Parser().parse(#"x = \frac{a}{b}"#).linearizedText
        let document = try render("See [the $x = \\frac{a}{b}$ rule](https://example.org) here.\n")

        #expect(document.formulas.map(\.alternateText) == [spoken])
        #expect(document.drawn("P").contains("here"))
        // One link, with the formula inside it.
        let links = document.reader.structure.flatMap(\.flattened).filter { $0.type == "Link" }
        #expect(links.count == 1)
        #expect(links.first?.children.map(\.type) == ["Formula"])
    }

    @Test("a formula that wraps inside a link is one Formula inside one Link")
    func wrappedInsideALink() throws {
        let source = (1 ... 60).map { "a_{\($0)}" }.joined(separator: " + ")
        let document = try render("See [the $\(source)$ sum](https://example.org) here.\n")

        let links = document.reader.structure.flatMap(\.flattened).filter { $0.type == "Link" }
        #expect(links.count == 1)
        #expect(links.first?.children.map(\.type) == ["Formula"])
        #expect(document.formulas.count == 1)
    }

    @Test("a formula in a heading, a list item and a table cell is one Formula in each")
    func insideOtherBlocks() throws {
        let markdown = """
        # Sum $x + y$

        - item $a = \\frac{b}{c}$
        - next

        | A | B |
        |---|---|
        | $x^2$ | plain |

        After.

        """
        let document = try render(markdown)

        #expect(document.formulas.count == 3)
        #expect(document.formulas.allSatisfy { $0.markedContentCount >= 1 && $0.children.isEmpty })
    }

    @Test("source that is no formula, and a paragraph without one, make no Formula")
    func noFormula() throws {
        #expect(try render("Before $\\frac{$ after.\n").formulas.isEmpty)
        #expect(try render("Just words here.\n").formulas.isEmpty)
    }
}
