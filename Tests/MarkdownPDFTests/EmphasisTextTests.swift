import Foundation
import MarkdownPDF
import Testing

/// The pairing itself is held in ExtendedMarkdown. This holds that the page says what the source says.
@Suite("Emphasis on the page")
struct EmphasisTextTests {
    @Test("words and sums keep their characters, and emphasis leaves none")
    func text() throws {
        let markdown = "The name snake_case_name, two * three * four, ***both*** and **bold *in* it**.\n"
        let text = try PDFValidation.text(MarkdownPDF.Render.Engine().render(markdown: markdown))
        let line = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        #expect(line.contains("The name snake_case_name, two * three * four, both and bold in it."), "\(line)")
    }
}
