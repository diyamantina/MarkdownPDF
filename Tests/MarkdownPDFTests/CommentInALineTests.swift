import Foundation
import MarkdownPDF
import Testing

/// What stands in an HTML comment inside a line is drawn as it is written, or not at all when comments are left out.
@Suite("A comment in a line keeps its signs")
struct CommentInALineTests {
    private static let comment = "<!-- @_lifetime(self: copy self) mutating func append<T>(_ value: T) -->"

    private func text(_ markdown: String, ignoring: Bool) throws -> String {
        let options = MarkdownPDF.Render.Options(ignoreHTMLComments: ignoring ? .enabled : .disabled)
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
        return try MarkdownPDF.Inspect.Reader(data: data).pages.map(\.text).joined(separator: " ")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    @Test("in a list, a heading and a paragraph", arguments: ["- `append` \(comment)", "# append \(comment)", "append \(comment)"])
    func drawn(markdown: String) throws {
        let drawn = try text(markdown, ignoring: false)
        #expect(drawn.contains(Self.comment), "\(drawn)")
        let ignored = try text(markdown, ignoring: true)
        #expect(ignored.contains("append"))
        #expect(!ignored.contains("lifetime"), "\(ignored)")
    }

    @Test("in a cell of a table, where the line is broken")
    func cell() throws {
        let drawn = try text("| a | b |\n|---|---|\n| x | <!-- _y_ *z* --> |", ignoring: false)
        #expect(drawn.contains("<!-- _y_ *z* -->"), "\(drawn)")
    }
}
