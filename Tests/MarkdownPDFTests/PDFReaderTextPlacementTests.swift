import Foundation
@testable import MarkdownPDF
import Testing

/// Text whose letters are placed by the text operators themselves: strings one after another, `Tc`, `Tw`, `Tz` and the numbers of a `TJ`.
/// The font is Courier, where each letter is 0.6 of the size wide, so at size 10 a letter moves the pen by 6.
@Suite("The reader and text that is placed piece by piece")
struct PDFReaderTextPlacementTests {
    typealias Reader = MarkdownPDF.Inspect.Reader

    private static func page(_ content: String) throws -> Reader.Page {
        let font = "<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>"
        return try Reader(data: HandWrittenPDF.onePage(content: content, fontObjects: [font])).pages[0]
    }

    private static func near(_ values: [Double], _ expected: [Double]) -> Bool {
        values.count == expected.count && zip(values, expected).allSatisfy { abs($0 - $1) < 1e-9 }
    }

    @Test("Strings shown one after another go on where the last one ended, with and without character spacing")
    func piecesOfOneWord() throws {
        let page = try Self.page("BT /F1 10 Tf 20 50 Td (du) Tj 0.12 Tc (r) Tj 0 Tc (ing the) Tj -0.12 Tc ( w) Tj 0 Tc (alk) Tj ET")
        #expect(page.text == "during the walk")
        #expect(page.words.map(\.text) == ["during", "the", "walk"])
        #expect(Self.near(page.words.map(\.x), [20, 62.12, 86]))
        #expect(Self.near(page.words.map(\.width), [36.12, 18, 23.88]))
    }

    @Test("Td counts from the start of the line, not from the end of what was shown")
    func nextLine() throws {
        let page = try Self.page("BT /F1 10 Tf 20 50 Td (one) Tj ( two) Tj 0 -12 Td (three) Tj ET")
        #expect(page.text == "one two\nthree")
        #expect(Self.near(page.words.map(\.x), [20, 44, 20]))
    }

    @Test("The numbers of a TJ move the pen: a small one keeps the word, a large one ends it")
    func numbersInAnArray() throws {
        let page = try Self.page("BT /F1 10 Tf 20 50 Td [(ke) 50 (rn) -600 (ed) -100] TJ (x) Tj ET")
        #expect(page.words.map(\.text) == ["kern", "edx"])
        #expect(Self.near(page.words.map(\.x), [20, 49.5]))
        #expect(Self.near(page.words.map(\.width), [23.5, 19]))
        #expect(Self.near(page.runs.map(\.x), [20, 62.5]))
        #expect(Self.near(page.runs.map(\.width), [41.5, 6]))
    }

    @Test("Word spacing is added to the space only, and the horizontal scale to everything")
    func wordSpacingAndScale() throws {
        let page = try Self.page("BT /F1 10 Tf 4 Tw 50 Tz 1 Tc 20 50 Td (ab cd) Tj ET")
        #expect(page.words.map(\.text) == ["ab", "cd"])
        #expect(Self.near(page.words.map(\.x), [20, 32.5]))
        #expect(Self.near(page.words.map(\.width), [6.5, 6.5]))
    }

    @Test("Q brings back the font, the size and the spacing that q kept")
    func graphicsState() throws {
        let page = try Self.page("BT /F1 10 Tf q /F1 20 Tf 3 Tc 200 Tz Q 20 50 Td (ab) Tj (c) Tj ET")
        #expect(page.words == [Reader.Word(x: 20, y: 50, width: 18, fontSize: 10, text: "abc")])
        #expect(try Self.page("Q BT /F1 10 Tf 20 50 Td (a) Tj ET").text == "a")
    }

    @Test("States nested deeper than are kept are counted: every Q finds its level, and the text is still read")
    func deepGraphicsStates() throws {
        // size 10 outside, 20 from level 1, 30 from level 300, and 299 Q bring back level 1
        let deep = "BT /F1 10 Tf q /F1 20 Tf " + String(repeating: "q ", count: 299) + "/F1 30 Tf 20 90 Td (a) Tj "
        let page = try Self.page(deep + String(repeating: "Q ", count: 299) + "0 -30 Td (b) Tj Q 0 -30 Td (c) Tj ET")
        #expect(page.text == "a\nb\nc")
        #expect(page.words.map(\.fontSize) == [30, 20, 10])
        #expect(try Self.page(String(repeating: "q ", count: 5000) + "BT /F1 10 Tf 20 50 Td (a) Tj ET").text == "a")
    }

    @Test("T*, the apostrophe and the quotation mark go to the next line, by TL or by the last TD")
    func nextLineOperators() throws {
        let page = try Self.page("BT /F1 10 Tf 12 TL 20 80 Td (one) Tj T* (two) Tj (three) ' 4 1 (a b) \" (c) Tj ET")
        #expect(page.text == "one\ntwo\nthree\na bc")
        #expect(Self.near(page.words.map(\.y), [80, 68, 56, 44, 44]))
        // a: 6 and 1 of character spacing; the space 6, 1 and 4 of word spacing
        #expect(Self.near(page.words.map(\.x), [20, 20, 20, 20, 38]))
        #expect(Self.near(page.words.suffix(1).map(\.width), [13]))

        let after = try Self.page("BT /F1 10 Tf 20 80 Td (one) Tj 5 -15 TD (two) Tj T* (three) Tj q 1 TL Q T* (four) Tj ET")
        #expect(Self.near(after.words.map(\.y), [80, 65, 50, 35]))
        #expect(Self.near(after.words.map(\.x), [20, 25, 25, 25]))
    }

    @Test("Spacing without a number, and a line operator without its string, are refused")
    func refusals() {
        for content in ["BT /F1 10 Tf Tc (a) Tj ET", "BT /F1 10 Tf (x) Tw ET", "BT 1 2 Tz ET", "BT (a) TL ET", "BT /F1 10 Tf 1 ' ET", "BT /F1 10 Tf 1 (a) \" ET"] {
            #expect(throws: Reader.ReadError.self) { try Self.page(content) }
        }
    }
}
