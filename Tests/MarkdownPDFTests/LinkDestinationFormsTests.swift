import Foundation
@testable import MarkdownPDF
import Testing

/// The address of a link annotation as the engine's own reader reads it back from the PDF, for the destination forms the Markdown reader
/// (the ExtendedMarkdown package) accepts: balanced parentheses, a backslash before a parenthesis, and angle brackets (CommonMark 0.31.2,
/// section 6.3). The reader is the oracle: the address in the file must be the one the author meant, and an address with none of these
/// characters must be the one it always was.
@Suite("Link destinations with parentheses, escapes and angle brackets reach the annotation")
struct LinkDestinationFormsTests {
    private func addresses(_ markdown: String, tagged: Bool = false) throws -> Set<MarkdownPDF.Inspect.Reader.LinkTarget> {
        let options = tagged ? MarkdownPDF.Render.Options(title: "Links", taggedPDF: .enabled) : MarkdownPDF.Render.Options(title: "Links")
        let reader = try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
        return Set(reader.links.map(\.target))
    }

    @Test("a destination holding parentheses, escapes or angle brackets is one address", arguments: [
        ("[link](https://example.com/docs/x_(y)/)", "https://example.com/docs/x_(y)/"),
        ("[link](https://example.com/((deep))/)", "https://example.com/((deep))/"),
        (#"[link](https://example.com/a\(x\)/)"#, "https://example.com/a(x)/"),
        ("[link](<https://example.com/x>)", "https://example.com/x"),
        ("[link](<https://example.com/x_(y>)", "https://example.com/x_(y"),
    ])
    func forms(markdown: String, address: String) throws {
        #expect(try addresses(markdown) == [.uri(address)])
        #expect(try addresses(markdown, tagged: true) == [.uri(address)])
    }

    @Test("a destination with none of them is the address it always was", arguments: [
        ("[link](https://example.com/x)", "https://example.com/x"),
        (#"[link](https://example.com/x "A title")"#, "https://example.com/x"),
        ("[link](mailto:someone@example.com)", "mailto:someone@example.com"),
    ])
    func plain(markdown: String, address: String) throws {
        #expect(try addresses(markdown) == [.uri(address)])
    }

    @Test("text after a link with a balanced pair stays text")
    func textAfter() throws {
        let reader = try MarkdownPDF.Inspect.Reader(
            data: MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Links"))
                .render(markdown: "See [the page](https://example.com/x_(y)) now."),
        )
        #expect(reader.pages.flatMap(\.lines) == ["See the page now."])
    }
}
