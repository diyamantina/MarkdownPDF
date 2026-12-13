@testable import MarkdownPDF
import Testing

/// The numbers on a chart axis are printed as whole numbers when they are whole, whatever their size, and the text is the same on every
/// platform. `Int` is 32 bits on WebAssembly (wasm32): a label above 2147483647 converted with `Int` traps there, and one bounded by `Int.max`
/// printed `3e+09` there and `3000000000` on the Mac, so the same chart differed by platform. The labels are converted with `Int64`.
///
/// What this test proves on the machine that runs it is the text. That the text is also the same under wasm32 is proved only by a run of the
/// compiled module (`Knowledge/wasm32-build.md`): on a 64-bit machine `Int` and `Int64` are the same type, so this test is green for the old
/// code too and cannot tell them apart.
@Suite("Chart axis numbers: whole numbers above 2^31")
struct ChartNumberFormatTests {
    private func pdfText(_ markdown: String) throws -> String {
        try PDFInspector(MarkdownPDF.Render.Engine().render(markdown: markdown)).text
    }

    @Test("a line chart of 3 to 5 thousand million labels its axis with every digit, never with an exponent")
    func labelsAbove2To31() throws {
        let text = try pdfText("""
        ```chart
        type: line
        x: 1, 2, 3
        series: Count = 3000000000, 4000000000, 5000000000
        ```
        """)
        for label in ["3000000000", "3500000000", "4000000000", "4500000000", "5000000000"] {
            #expect(text.contains(label), Comment(rawValue: label))
        }
        #expect(!text.contains("e+09"))
    }

    @Test("a whole number of the largest size an Int64 prints in full, and one beyond the bound prints in the compact form without trapping")
    func labelsAtTheBound() throws {
        let text = try pdfText("""
        ```chart
        type: line
        x: 1, 2
        series: Count = 4000000000000000000, 8000000000000000000
        ```
        """)
        #expect(text.contains("4000000000000000000"))
        #expect(text.contains("8000000000000000000"))
        let beyond = try pdfText("""
        ```chart
        type: line
        x: 1, 2
        series: Count = 10000000000000000000, 20000000000000000000
        ```
        """)
        #expect(beyond.contains("e+19"))
    }
}
