import Foundation
@testable import MarkdownPDF
import Testing

/// In a tagged document a link is a `Link` structure element: its children are the marked content of the link text and an object reference
/// to the link annotation, and the annotation holds the key of its entry in the parent tree (ISO 32000-1, 14.7.4.3, 14.7.4.4 and 14.8.4.4.2).
/// The engine's own reader is the oracle: it reads the structure tree, the object references and the annotations back. No claim about
/// PDF/UA is made here; only what those clauses say.
@Suite("Links in a tagged document are Link structure elements")
struct LinkStructureTests {
    private func render(_ markdown: String, tagged: Bool = true) throws -> MarkdownPDF.Inspect.Reader {
        let options = tagged ? MarkdownPDF.Render.Options(title: "Links", taggedPDF: .enabled) : MarkdownPDF.Render.Options(title: "Links")
        return try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine(options: options).render(markdown: markdown))
    }

    private func pdf(_ markdown: String) throws -> Data {
        try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Links", taggedPDF: .enabled)).render(markdown: markdown)
    }

    private func linkElements(_ reader: MarkdownPDF.Inspect.Reader) -> [MarkdownPDF.Inspect.Reader.StructureElement] {
        reader.structure.flatMap(\.flattened).filter { $0.type == "Link" }
    }

    @Test("One link in a paragraph is one Link element under the paragraph, with an object reference to its annotation")
    func oneLink() throws {
        let reader = try render("See [the page](https://example.com/a) now.")
        let paragraphs = reader.structure.flatMap(\.flattened).filter { $0.type == "P" }
        #expect(paragraphs.count == 1)
        let links = paragraphs.flatMap(\.children).filter { $0.type == "Link" }
        #expect(links.count == 1)
        let link = try #require(links.first)
        #expect(link.markedContentCount >= 1)
        #expect(link.annotations.map(\.subtype) == ["Link"])
        #expect(link.annotations.first?.target == .uri("https://example.com/a"))
    }

    @Test("Each link of a paragraph is its own Link element, in reading order")
    func twoLinks() throws {
        let reader = try render("[one](https://example.com/1) and [two](https://example.com/2).")
        let addresses = linkElements(reader).flatMap(\.annotations).compactMap(\.target)
        #expect(addresses == [.uri("https://example.com/1"), .uri("https://example.com/2")])
    }

    @Test("The annotation's StructParent is set, unique, and past the page keys of the parent tree")
    func structParentKeys() throws {
        let reader = try render("[one](https://example.com/1) [two](https://example.com/2)")
        let keys = reader.links.compactMap(\.structParent)
        #expect(keys.count == reader.links.count)
        #expect(!keys.isEmpty)
        #expect(Set(keys).count == keys.count)
        #expect(keys.allSatisfy { $0 >= reader.pages.count })
        let referenced = linkElements(reader).flatMap(\.annotations).compactMap(\.structParent)
        #expect(Set(referenced) == Set(keys))
    }

    /// A link of several words is one annotation over its line, not one per word (ISO 32000-1, 14.8.4.4.2).
    @Test("The words of a link on one line are one annotation and one object reference")
    func severalWordsOneAnnotation() throws {
        let reader = try render("See [the long page title](https://example.com/a) now.")
        #expect(reader.links.count == 1)
        #expect(linkElements(reader).flatMap(\.annotations).count == 1)
    }

    /// A link that wraps from one line to the next is one Link element with a single object reference, and its annotation names the active
    /// area of each line in `/QuadPoints` (ISO 32000-1, 14.8.4.4.2 and Table 173). The untagged file of the same text is the key for the number
    /// of lines: the page text read back as lines (the paragraph holds nothing but the link; an untagged file has one annotation for each
    /// word, so it cannot be the key).
    @Test("A link wrapped over lines is one Link element, one object reference, one annotation with a quadrilateral for each line")
    func wrappedLink() throws {
        let words = Array(repeating: "word", count: 80).joined(separator: " ")
        let markdown = "[\(words)](https://example.com/long)"
        let reader = try render(markdown)
        let lines = reader.pages.flatMap(\.lines).count
        #expect(lines >= 2)
        let links = linkElements(reader)
        #expect(links.count == 1)
        #expect(links.first?.annotations.count == 1)
        #expect(links.first?.annotations.first?.target == .uri("https://example.com/long"))
        #expect(links.first?.annotations.first?.quadPoints.count == 8 * lines)
        #expect(reader.links.count == 1)
        #expect(reader.links.first?.quadPoints.count == 8 * lines)
        #expect(try MarkdownPDF.Inspect.Reader.structureIssues(in: pdf(markdown)).isEmpty)
    }

    @Test("The rectangle of a wrapped link bounds its quadrilaterals, each given counterclockwise from the lower left")
    func quadrilateralsInsideRectangle() throws {
        let words = Array(repeating: "word", count: 80).joined(separator: " ")
        let link = try #require(render("[\(words)](https://example.com/long)").links.first)
        let numbers = link.quadPoints
        try #require(numbers.count >= 16 && numbers.count % 8 == 0)
        let tolerance = 0.001
        for start in stride(from: 0, to: numbers.count, by: 8) {
            let quad = Array(numbers[start ..< start + 8])
            let xs = stride(from: 0, to: 8, by: 2).map { quad[$0] }
            let ys = stride(from: 1, to: 8, by: 2).map { quad[$0] }
            #expect(xs.min().map { $0 >= link.x - tolerance } == true)
            #expect(xs.max().map { $0 <= link.x + link.width + tolerance } == true)
            #expect(ys.min().map { $0 >= link.y - tolerance } == true)
            #expect(ys.max().map { $0 <= link.y + link.height + tolerance } == true)
            // lower left, lower right, upper right, upper left: the bottom edge is the first side (Table 173)
            #expect(quad[1] == quad[3])
            #expect(quad[5] == quad[7])
            #expect(quad[0] == quad[6])
            #expect(quad[2] == quad[4])
            #expect(quad[1] < quad[5])
            #expect(quad[0] < quad[2])
        }
    }

    @Test("A link that starts and ends inside a line wraps into one element, and the text around it stays in the paragraph")
    func wrappedLinkInsideText() throws {
        let words = Array(repeating: "word", count: 60).joined(separator: " ")
        let markdown = "Before the link [\(words)](https://example.com/mid) and after the link, more text."
        let reader = try render(markdown)
        #expect(linkElements(reader).count == 1)
        #expect(linkElements(reader).first?.annotations.count == 1)
        #expect(try reader.pages.map(\.text) == render(markdown, tagged: false).pages.map(\.text))
        #expect(try MarkdownPDF.Inspect.Reader.structureIssues(in: pdf(markdown)).isEmpty)
    }

    @Test("Two different links that wrap are two elements, and a link in a list item wraps into one")
    func wrappedLinksInBlocks() throws {
        let words = Array(repeating: "word", count: 50).joined(separator: " ")
        let markdown = "[\(words)](https://example.com/one) [\(words)](https://example.com/two)\n\n- item [\(words)](https://example.com/three)"
        let reader = try render(markdown)
        let addresses = linkElements(reader).flatMap(\.annotations).compactMap(\.target)
        #expect(addresses == [.uri("https://example.com/one"), .uri("https://example.com/two"), .uri("https://example.com/three")])
        #expect(linkElements(reader).allSatisfy { $0.annotations.count == 1 })
        #expect(try MarkdownPDF.Inspect.Reader.structureIssues(in: pdf(markdown)).isEmpty)
    }

    /// One annotation cannot be on two pages, so a link that crosses a page break is one element for each page: the standard's answer for
    /// that case is not read (the issue file).
    @Test("A link that crosses a page break is one Link element for each page, each with one annotation")
    func linkAcrossPages() throws {
        let words = Array(repeating: "word", count: 1500).joined(separator: " ")
        let markdown = "[\(words)](https://example.com/pages)"
        let reader = try render(markdown)
        #expect(reader.pages.count >= 2)
        let links = linkElements(reader)
        #expect(links.count == reader.pages.count)
        #expect(links.allSatisfy { $0.annotations.count == 1 })
        #expect(try MarkdownPDF.Inspect.Reader.structureIssues(in: pdf(markdown)).isEmpty)
    }

    @Test("A link that wraps inside a table cell is one Link element with one annotation, and the text keeps its order", arguments: [
        "| Name | Notes |\n| --- | --- |\n| a | [%@](https://example.com/cell) |",
        "| Name | Notes |\n| --- | --- |\n| [%@](https://example.com/cell) | b |",
    ])
    func wrappedLinkInTableCell(template: String) throws {
        let words = Array(repeating: "word", count: 40).joined(separator: " ")
        let markdown = template.replacingOccurrences(of: "%@", with: words)
        let reader = try render(markdown)
        let links = linkElements(reader)
        #expect(links.count == 1)
        #expect(links.first?.annotations.count == 1)
        #expect((links.first?.annotations.first?.quadPoints.count ?? 0) >= 16)
        #expect(try reader.pages.map(\.text) == render(markdown, tagged: false).pages.map(\.text))
        #expect(try MarkdownPDF.Inspect.Reader.structureIssues(in: pdf(markdown)).isEmpty)
    }

    @Test("A link that wraps inside a heading is one Link element with one annotation, and the text keeps its order")
    func wrappedLinkInHeading() throws {
        let words = Array(repeating: "word", count: 30).joined(separator: " ")
        let markdown = "# [\(words)](https://example.com/heading)\n\nBody."
        let reader = try render(markdown)
        let links = linkElements(reader)
        #expect(links.count == 1)
        #expect(links.first?.annotations.count == 1)
        #expect((links.first?.annotations.first?.quadPoints.count ?? 0) >= 16)
        #expect(try reader.pages.map(\.text) == render(markdown, tagged: false).pages.map(\.text))
        #expect(try MarkdownPDF.Inspect.Reader.structureIssues(in: pdf(markdown)).isEmpty)
    }

    @Test("An untagged document has no structure and no StructParent")
    func untagged() throws {
        let reader = try render("[one](https://example.com/1)", tagged: false)
        #expect(reader.structure.isEmpty)
        #expect(reader.links.allSatisfy { $0.structParent == nil })
    }

    @Test("A tagged document without a link has no Link element")
    func noLink() throws {
        let reader = try render("Just a paragraph.")
        #expect(linkElements(reader).isEmpty)
    }

    @Test("Splitting the marked content leaves the text and its order as they were")
    func readingOrder() throws {
        let markdown = "Before [middle link](https://example.com/m) after.\n\nSecond paragraph."
        let tagged = try render(markdown).pages.map(\.text)
        let plain = try render(markdown, tagged: false).pages.map(\.text)
        #expect(tagged == plain)
    }

    @Test("The file passes the engine's own structure check")
    func structureIsSound() throws {
        let data = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Links", taggedPDF: .enabled))
            .render(markdown: "A [link](https://example.com/x) in a paragraph.\n\n- item [two](https://example.com/y)")
        #expect(MarkdownPDF.Inspect.Reader.structureIssues(in: data).isEmpty)
    }
}
