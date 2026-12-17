@testable import MarkdownPDF
import Testing

@Suite("Bidi paragraph ordering")
struct BidiParagraphOrderingTests {
    @Test("Keeps LTR paragraphs in logical order")
    func keepsLeftToRightParagraphsInLogicalOrder() {
        let paragraph = BidiParagraphOrdering().order("Alpha 123 beta")

        #expect(paragraph.baseDirection == .leftToRight)
        #expect(paragraph.visualRuns == [
            BidiParagraphOrdering.Run(
                sourceScalarRange: 0 ..< 14,
                sourceText: "Alpha 123 beta",
                displayText: "Alpha 123 beta",
                direction: .leftToRight,
                embeddingLevel: 0,
            ),
        ])
    }

    @Test("Reverses RTL paragraph runs for visual order")
    func reversesRightToLeftParagraphRunsForVisualOrder() {
        let paragraph = BidiParagraphOrdering().order(
            BidiFixtureText.hebrewABC + " " + BidiFixtureText.hebrewDE,
        )

        #expect(paragraph.baseDirection == .rightToLeft)
        #expect(paragraph.visualRuns == [
            BidiParagraphOrdering.Run(
                sourceScalarRange: 0 ..< 6,
                sourceText: BidiFixtureText.hebrewABC + " " + BidiFixtureText.hebrewDE,
                displayText: BidiFixtureText.hebrewDEVisual + " " + BidiFixtureText.hebrewABCVisual,
                direction: .rightToLeft,
                embeddingLevel: 1,
            ),
        ])
    }

    @Test("Orders mixed LTR and RTL runs in an LTR paragraph")
    func ordersMixedRunsInLeftToRightParagraph() {
        let paragraph = BidiParagraphOrdering().order("abc " + BidiFixtureText.hebrewAB + " def")

        #expect(paragraph.baseDirection == .leftToRight)
        #expect(paragraph.visualRuns == [
            BidiParagraphOrdering.Run(
                sourceScalarRange: 0 ..< 4,
                sourceText: "abc ",
                displayText: "abc ",
                direction: .leftToRight,
                embeddingLevel: 0,
            ),
            BidiParagraphOrdering.Run(
                sourceScalarRange: 4 ..< 6,
                sourceText: BidiFixtureText.hebrewAB,
                displayText: BidiFixtureText.hebrewABVisual,
                direction: .rightToLeft,
                embeddingLevel: 1,
            ),
            BidiParagraphOrdering.Run(
                sourceScalarRange: 6 ..< 10,
                sourceText: " def",
                displayText: " def",
                direction: .leftToRight,
                embeddingLevel: 0,
            ),
        ])
    }

    @Test("Keeps numbers LTR inside an RTL paragraph")
    func keepsNumbersLeftToRightInsideRightToLeftParagraph() {
        let paragraph = BidiParagraphOrdering().order(BidiFixtureText.hebrewAB + " 123 " + BidiFixtureText.hebrewGD)

        #expect(paragraph.baseDirection == .rightToLeft)
        #expect(paragraph.visualRuns == [
            BidiParagraphOrdering.Run(
                sourceScalarRange: 6 ..< 9,
                sourceText: " " + BidiFixtureText.hebrewGD,
                displayText: BidiFixtureText.hebrewGDVisual + " ",
                direction: .rightToLeft,
                embeddingLevel: 1,
            ),
            BidiParagraphOrdering.Run(
                sourceScalarRange: 3 ..< 6,
                sourceText: "123",
                displayText: "123",
                direction: .leftToRight,
                embeddingLevel: 2,
            ),
            BidiParagraphOrdering.Run(
                sourceScalarRange: 0 ..< 3,
                sourceText: BidiFixtureText.hebrewAB + " ",
                displayText: " " + BidiFixtureText.hebrewABVisual,
                direction: .rightToLeft,
                embeddingLevel: 1,
            ),
        ])
    }

    @Test("Keeps Arabic-Indic numbers LTR inside an RTL paragraph")
    func keepsArabicIndicNumbersLeftToRightInsideRightToLeftParagraph() {
        let paragraph = BidiParagraphOrdering().order(
            BidiFixtureText.hebrewAB + " " + BidiFixtureText.arabicIndic12 + " " + BidiFixtureText.hebrewGD,
        )

        #expect(paragraph.baseDirection == .rightToLeft)
        #expect(paragraph.visualRuns == [
            BidiParagraphOrdering.Run(
                sourceScalarRange: 5 ..< 8,
                sourceText: " " + BidiFixtureText.hebrewGD,
                displayText: BidiFixtureText.hebrewGDVisual + " ",
                direction: .rightToLeft,
                embeddingLevel: 1,
            ),
            BidiParagraphOrdering.Run(
                sourceScalarRange: 3 ..< 5,
                sourceText: BidiFixtureText.arabicIndic12,
                displayText: BidiFixtureText.arabicIndic12,
                direction: .leftToRight,
                embeddingLevel: 2,
            ),
            BidiParagraphOrdering.Run(
                sourceScalarRange: 0 ..< 3,
                sourceText: BidiFixtureText.hebrewAB + " ",
                displayText: " " + BidiFixtureText.hebrewABVisual,
                direction: .rightToLeft,
                embeddingLevel: 1,
            ),
        ])
    }

    @Test("Mirrors paired punctuation in RTL visual runs")
    func mirrorsPairedPunctuationInRightToLeftVisualRuns() {
        let paragraph = BidiParagraphOrdering().order(BidiFixtureText.hebrewAB + " (123) " + BidiFixtureText.hebrewGD)

        #expect(paragraph.baseDirection == .rightToLeft)
        #expect(paragraph.visualRuns.map(\.displayText).joined() == BidiFixtureText.hebrewGDVisual + " (123) " + BidiFixtureText.hebrewABVisual)
    }

    @Test("Detects RTL text")
    func detectsRightToLeftText() {
        let ordering = BidiParagraphOrdering()

        #expect(ordering.containsRightToLeftText(BidiFixtureText.hebrewAB))
        #expect(ordering.containsRightToLeftText("CODE " + BidiFixtureText.arabicSalam))
        #expect(!ordering.containsRightToLeftText("CODE 123"))
    }

    /// The line as it stands on the page, from left to right.
    private func drawn(_ text: String) -> String {
        BidiParagraphOrdering().order(text).visualRuns.map(\.displayText).joined()
    }

    @Test("what stands between two words of one direction goes with them", arguments: [
        // Two Hebrew words in an English sentence, two English ones in a Hebrew sentence.
        ("see \u{5D0}\u{5D1} \u{5D2}\u{5D3} now", "see \u{5D3}\u{5D2} \u{5D1}\u{5D0} now"),
        ("\u{5D0}\u{5D1} hello world \u{5D2}\u{5D3}", "\u{5D3}\u{5D2} hello world \u{5D1}\u{5D0}"),
        ("\u{5D0} (b c) \u{5D2}", "\u{5D2} (b c) \u{5D0}"), ("a (\u{5D0} \u{5D1}) c", "a (\u{5D1} \u{5D0}) c"),
        ("\u{5D0} \u{AB}\u{5D1}\u{BB}", "\u{AB}\u{5D1}\u{BB} \u{5D0}"),
        ("\u{5D0}.", ".\u{5D0}"), ("a \u{5D0}.", "a \u{5D0}."),
    ])
    func between(_ text: String, _ expected: String) {
        #expect(drawn(text) == expected)
    }

    @Test("a number keeps its digits and signs in their order", arguments: [
        ("\u{5D0} 1,234 \u{5D1}", "\u{5D1} 1,234 \u{5D0}"), ("\u{5D0} 1,234.50 \u{5D1}", "\u{5D1} 1,234.50 \u{5D0}"), ("\u{5D0} 12:30 \u{5D1}", "\u{5D1} 12:30 \u{5D0}"),
        ("\u{5D0} 50% \u{5D1}", "\u{5D1} 50% \u{5D0}"), ("\u{5D0} $50 \u{5D1}", "\u{5D1} $50 \u{5D0}"), ("\u{628} 1,234 \u{628}", "\u{628} 1,234 \u{628}"),
        ("\u{628} \u{661}\u{66B}\u{662} \u{628}", "\u{628} \u{661}\u{66B}\u{662} \u{628}"), ("a \u{5D0} 1 2", "a 2 1 \u{5D0}"),
        // Two numbers are two parts, and the line reads them from the right.
        ("\u{5D0} 1 2 \u{5D1}", "\u{5D1} 2 1 \u{5D0}"),
    ])
    func numbers(_ text: String, _ expected: String) {
        #expect(drawn(text) == expected)
    }

    @Test("a control orders the line and is not drawn", arguments: [
        // A mark after the point puts it to the left of an English word in a Hebrew line.
        ("\u{5D0} b.", ".b \u{5D0}"), ("\u{5D0} b.\u{200E}", "b. \u{5D0}"), ("a \u{5D0}!\u{200F} b", "a !\u{5D0} b"),
        ("\u{202E}abc\u{202C}", "cba"), ("\u{2067}a \u{5D0}\u{2069}", "\u{5D0} a"), ("\u{2068}\u{5D0}\u{2069} 1", "\u{5D0} 1"), ("a\u{200E}b", "ab"), ("\u{200F}", ""),
        // One that is never closed holds to the end of the line.
        ("\u{202B}a \u{5D0}", "\u{5D0} a"),
    ])
    func controls(_ text: String, _ expected: String) {
        #expect(drawn(text) == expected)
    }

    @Test("what is read is the text without its controls, each part where it stands")
    func source() {
        let runs = BidiParagraphOrdering().order("a\u{200E}b \u{5D0}\u{5B8}\u{5D1}").visualRuns
        #expect(runs.map(\.sourceText) == ["ab ", "\u{5D0}\u{5B8}\u{5D1}"])
        #expect(runs.map(\.sourceScalarRange) == [0 ..< 4, 4 ..< 7])
        // A mark stays on its letter.
        #expect(runs.map(\.displayText) == ["ab ", "\u{5D1}\u{5D0}\u{5B8}"])
    }
}

private enum BidiFixtureText {
    static let hebrewAB = "\u{05D0}\u{05D1}"
    static let hebrewABC = "\u{05D0}\u{05D1}\u{05D2}"
    static let hebrewDE = "\u{05D3}\u{05D4}"
    static let hebrewGD = "\u{05D2}\u{05D3}"
    static let hebrewABVisual = "\u{05D1}\u{05D0}"
    static let hebrewABCVisual = "\u{05D2}\u{05D1}\u{05D0}"
    static let hebrewDEVisual = "\u{05D4}\u{05D3}"
    static let hebrewGDVisual = "\u{05D3}\u{05D2}"
    static let arabicIndic12 = "\u{0661}\u{0662}"
    static let arabicSalam = "\u{0633}\u{0644}\u{0627}\u{0645}"
}
