import Foundation
@testable import MarkdownPDF
import Testing

/// A link is a link wherever it stands: the file holds an annotation to its address when the link is alone in a paragraph, a list item, a quote,
/// a table cell or a heading, and in a sentence. The engine's reader is the oracle. Each shape is its own argument, so a run lists every shape
/// that fails.
@Suite("Links alone in a block reach the annotation")
struct AutolinkAnnotationTests {
    private func addresses(_ markdown: String) throws -> Set<MarkdownPDF.Inspect.Reader.LinkTarget> {
        let reader = try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Links")).render(markdown: markdown))
        return Set(reader.links.map(\.target))
    }

    @Test("an autolink alone in a paragraph keeps its address", arguments: [
        "https://example.com/a",
        "https://example.com/a_b",
        "https://example.com/a_(b)_c",
        "https://example.com/a(b)",
        "mailto:someone@example.com",
    ])
    func alone(address: String) throws {
        #expect(try addresses("<\(address)>") == [.uri(address)])
    }

    @Test("a link in each kind of block", arguments: [
        ("See <https://example.com/a> for more.", "sentence, autolink"),
        ("[page](https://example.com/a)", "paragraph, inline link"),
        ("<https://example.com/a>", "paragraph, autolink"),
        ("- <https://example.com/a>", "bullet item, autolink"),
        ("- [page](https://example.com/a)", "bullet item, inline link"),
        ("1. <https://example.com/a>", "numbered item, autolink"),
        ("> <https://example.com/a>", "quote, autolink"),
        ("> [page](https://example.com/a)", "quote, inline link"),
        ("| a |\n| --- |\n| <https://example.com/a> |", "table cell, autolink"),
        ("| a |\n| --- |\n| [page](https://example.com/a) |", "table cell, inline link"),
        ("# <https://example.com/a>", "heading, autolink"),
        ("# [page](https://example.com/a)", "heading, inline link"),
        ("<https://example.com/a>\ntext after it", "autolink first line of a paragraph"),
    ])
    func shapes(markdown: String, shape: String) throws {
        #expect(try addresses(markdown) == [.uri("https://example.com/a")], "\(shape)")
    }
}
