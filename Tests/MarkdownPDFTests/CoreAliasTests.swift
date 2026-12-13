import MarkdownPDF
import Testing

/// Every name that MarkdownPDF published for the Markdown core before it moved to ExtendedMarkdown still compiles and means
/// the same: this file names each type, each nested type, each initializer and each case. A removed alias is a compile error
/// in this file, which is the point of it; the assertions only keep the names from being unused.
@Suite("Core aliases: the published names of the Markdown core still work")
struct CoreAliasTests {
    @Test("the parser, its options and the document it returns are reachable by the old names")
    func parserNames() {
        let options = MarkdownPDF.Input.Parser.Options(mathTypesetting: true, indexMarkers: true, ignoreHTMLComments: true)
        let parser = MarkdownPDF.Input.Parser(options: options)
        let document: MarkdownPDF.Input.Document = parser.parse("# Title\n\nText with $x$ and {{index: term}}.\n")
        #expect(document.blocks.count == 2)
        #expect(MarkdownPDF.Input.Parser.maximumNestingDepth == 32)
        #expect(MarkdownPDF.Input.Document(blocks: []).blocks.isEmpty)
        #expect(MarkdownPDF.Input.Parser().options == MarkdownPDF.Input.Parser.Options())
    }

    @Test("every block case, its nested types and every inline case are reachable by the old names")
    func blockAndInlineNames() {
        let item = MarkdownPDF.Input.Block.ListItem(blocks: [.paragraph([.text("a")])], checkbox: .checked)
        let table = MarkdownPDF.Input.Block.Table(
            headers: [[.text("h")]],
            alignments: [.leading, .center, .trailing],
            rows: [[[.text("c")]]],
        )
        let blocks: [MarkdownPDF.Input.Block] = [
            .heading(level: 1, content: [.text("t")]),
            .paragraph([.softBreak, .lineBreak, .code("c"), .emphasis([]), .strong([]), .strikethrough([])]),
            .blockQuote([]),
            .unorderedList([item]),
            .orderedList(start: 1, items: [item]),
            .codeBlock(info: nil, code: ""),
            .displayMath(MarkdownPDF.Input.Math(source: "x", mode: .display)),
            .table(table),
            .thematicBreak,
            .pageBreak,
            .html(""),
            .footnoteDefinition(label: "1", blocks: []),
        ]
        let inlines: [MarkdownPDF.Input.Inline] = [
            .inlineMath(MarkdownPDF.Input.Math(source: "x", mode: .inline)),
            .link(children: [], destination: "d", title: nil),
            .image(alt: "a", source: "s", title: nil),
            .footnoteReference(label: "1"),
            .indexMarker(term: "t"),
        ]
        #expect(blocks.count == 12)
        #expect(inlines.count == 5)
        #expect(MarkdownPDF.Input.Math(source: "x", mode: .display).delimitedSource.isEmpty == false)
    }
}
