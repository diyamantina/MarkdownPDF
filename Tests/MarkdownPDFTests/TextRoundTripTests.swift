import Foundation
@testable import MarkdownPDF
import Testing

/// What is drawn is what the reader extracts (issue 70). Each row is a script or a class of characters, its source
/// text and how the reader gives it back. The relation is exact, scalar by scalar.
@Suite("Text extraction round trip")
struct TextRoundTripTests {
    enum Outcome: Sendable {
        /// The source text, scalar for scalar.
        case equal
        /// A stated difference that is intended.
        case dropped(Unicode.Scalar)
        /// The source text under Unicode canonical equivalence: a letter's points may come back in another order
        /// that means the same.
        case canonicallyEqual
        /// The engine refuses the script.
        case refused
    }

    struct Row: Sendable, CustomTestStringConvertible {
        var name: String
        var source: String
        var outcome: Outcome

        var testDescription: String {
            name
        }
    }

    static let table: [Row] = [
        Row(name: "Latin with accents", source: "Čvrsta żółć naïve façade, Ærø ß Đ", outcome: .equal),
        Row(name: "Greek", source: "Αλφάβητο και ᾶ", outcome: .equal),
        Row(name: "Cyrillic", source: "Съешь ещё этих булок, Ђ ї", outcome: .equal),
        Row(name: "Armenian", source: "Բարեւ", outcome: .equal),
        Row(name: "Georgian", source: "გამარჯობა", outcome: .equal),
        Row(name: "Chinese, Japanese, Korean", source: "汉字かなカナ한글", outcome: .equal),
        Row(name: "Hebrew", source: "שלום עולם", outcome: .equal),
        Row(name: "Hebrew in Latin", source: "abc שלום 123 def", outcome: .equal),
        Row(
            name: "pointed Hebrew",
            source: "\u{05E9}\u{05B8}\u{05C1}\u{05DC}\u{05D5}\u{05B9}\u{05DD}",
            outcome: .canonicallyEqual,
        ),
        Row(
            name: "Arabic",
            source: "\u{0645}\u{0631}\u{062D}\u{0628}\u{0627} \u{0628}\u{0627}\u{0644}\u{0639}\u{0627}\u{0644}\u{0645}",
            outcome: .equal,
        ),
        Row(
            name: "Arabic with marks and digits",
            source: "\u{0645}\u{064E}\u{0631}\u{0652}\u{062D}\u{064E}\u{0628}\u{064B}\u{0627} \u{0661}\u{0662}\u{0663}",
            outcome: .equal,
        ),
        Row(name: "Arabic lam-alef ligature", source: "\u{0644}\u{0627} \u{0633}\u{0644}\u{0627}\u{0645}", outcome: .equal),
        Row(name: "Arabic in Latin", source: "abc \u{0645}\u{0631}\u{062D}\u{0628}\u{0627} 123 def", outcome: .equal),
        Row(name: "Devanagari", source: "नमस्ते दुनिया", outcome: .refused),
        Row(name: "Thai", source: "สวัสดีชาวโลก", outcome: .refused),
        Row(name: "emoji", source: "a 😀 b", outcome: .equal),
        Row(name: "emoji joined", source: "a 👩‍👩‍👧 b", outcome: .equal),
        Row(name: "emoji flag", source: "a 🇭🇷 b", outcome: .equal),
        Row(name: "emoji skin tone", source: "a 👍🏽 b", outcome: .equal),
        Row(name: "emoji keycap", source: "a 1️⃣ b", outcome: .equal),
        Row(name: "ligature pairs", source: "office fluffy affiliate", outcome: .equal),
        Row(name: "ligature characters", source: "ﬁ ﬂ", outcome: .equal),
        Row(name: "combining marks", source: "e\u{0301} n\u{0303} a\u{0308}\u{0304} q\u{0323}", outcome: .equal),
        Row(name: "symbols and punctuation", source: "€ £ ¥ → ≤ ∑ ½ … – “q” ‘r’", outcome: .equal),
        Row(name: "no-break and thin space", source: "a\u{00A0}b\u{2009}c", outcome: .equal),
        // Both only say where a line may break; neither is drawn.
        Row(name: "soft hyphen", source: "soft\u{00AD}hyphen", outcome: .dropped("\u{00AD}")),
        Row(name: "zero width space", source: "c\u{200B}d", outcome: .dropped("\u{200B}")),
    ]

    private static let options = [
        MarkdownPDF.Render.Options(),
        MarkdownPDF.Render.Options(embeddedFonts: .dejaVu),
    ]

    @Test("each script comes back as the table says", arguments: table)
    func roundTrip(row: Row) throws {
        for options in Self.options {
            let engine = MarkdownPDF.Render.Engine(options: options)
            if case .refused = row.outcome {
                #expect(throws: (any Error).self) {
                    try engine.render(markdown: row.source)
                }
                continue
            }
            let data = try engine.render(markdown: row.source)
            let got = try Array(PDFValidation.text(data).unicodeScalars)
            switch row.outcome {
            case .equal:
                #expect(got == Array(row.source.unicodeScalars))
            case let .dropped(scalar):
                #expect(got == row.source.unicodeScalars.filter { $0 != scalar })
            case .canonicallyEqual:
                // String comparison is by canonical equivalence.
                #expect(String(String.UnicodeScalarView(got)) == row.source)
            case .refused:
                break
            }
        }
    }

    @Test("a right to left run that never ends is refused")
    func unendedVisualOrderIsRefused() throws {
        var data = try MarkdownPDF.Render.Engine(options: Self.options[1]).render(markdown: "\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}")
        let start = try #require(data.range(of: Data("/VisualOrder BMC".utf8)))
        let end = try #require(data.range(of: Data("EMC".utf8), in: start.upperBound ..< data.endIndex))
        data.replaceSubrange(end, with: Data("   ".utf8))
        #expect(throws: MarkdownPDF.Inspect.Reader.ReadError.self) {
            try PDFValidation.text(data)
        }
    }

    @Test("a wrong ToUnicode entry is caught")
    func wrongToUnicodeIsCaught() throws {
        let data = try MarkdownPDF.Render.Engine(options: Self.options[1]).render(markdown: "Ωmega")
        #expect(try PDFValidation.text(data) == "Ωmega")

        // Ω is U+03A9. Its entry in the character map is made to say U+03AA: the glyph drawn is the same.
        var damaged = data
        let entry = try #require(damaged.range(of: Data("<03A9>".utf8)))
        damaged.replaceSubrange(entry, with: Data("<03AA>".utf8))
        #expect(try PDFValidation.text(damaged) == "Ϊmega")
    }
}
