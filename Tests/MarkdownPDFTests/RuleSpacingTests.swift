@testable import MarkdownPDF
import Testing

/// Oracle: the theme gives a text of 11 points 18 points from a rule to the next baseline. The distance grows with the text, so the
/// letters, which reach 0.75 of their size above the baseline, never touch the rule.
@Suite("Rule spacing")
struct RuleSpacingTests {
    @Test("the text after a rule keeps its distance at every size", arguments: [8.0, 11, 20, 32])
    func distanceGrowsWithTheText(size: Double) throws {
        let options = MarkdownPDF.Render.Options(baseFontSize: size)
        let pdf = try MarkdownPDF.Render.Engine(options: options).render(markdown: "Before.\n\n***\n\nAfter.\n")
        let page = try #require(ContentStreamGeometry(pdf: pdf).pages.first)
        let after = try #require(page.texts.first { $0.string.hasPrefix("After") })
        let rule = try #require(PDFInspector(pdf).streams.compactMap {
            $0.body.firstMatch(of: #/[0-9.]+ ([0-9.]+) m [0-9.]+ ([0-9.]+) l S/#)
        }.first)
        #expect(rule.1 == rule.2)
        let y = try #require(Double(rule.1))
        #expect(abs((y - after.y) - size * 18 / 11) < 0.002, "\(y - after.y) points from the rule to the baseline")
        #expect(y > after.top)
    }
}
