import Foundation
@testable import MarkdownPDF
import Testing

/// In a tagged document a link is a `Link` structure element: its children are the marked content of the link text and an object reference
/// to the link annotation, and the annotation holds the key of its entry in the parent tree (ISO 32000-1, 14.7.4.3, 14.7.4.4 and 14.8.4.4.2).
/// The engine's own reader is the oracle: it reads the structure tree, the object references and the annotations back. No claim about
/// PDF/UA is made here; only what those clauses say.
@Suite("Links in a tagged document are Link structure elements")
struct LinkStructureTests {
    private func render(_ markdown: String, tagged: Bool = true) throws -> PDFDocumentReader {
        let options = tagged ? PDFOptions(title: "Links", taggedPDF: .enabled) : PDFOptions(title: "Links")
        return try PDFDocumentReader(data: MarkdownPDFRenderer(options: options).render(markdown: markdown))
    }

    private func linkElements(_ reader: PDFDocumentReader) -> [PDFDocumentReader.StructureElement] {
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

    /// A link that wraps is, today, one Link element per line, each with its own annotation. The standard asks for one element and
    /// one object reference with a QuadPoints annotation over the whole wrapped span: that is not done (the issue file
    /// `2026-12-07-link-wrapped-over-lines-is-one-element-per-line`).
    @Test("A link wrapped over lines has a Link element on each line, each with one annotation to the same address")
    func wrappedLink() throws {
        let words = Array(repeating: "word", count: 80).joined(separator: " ")
        let reader = try render("[\(words)](https://example.com/long)")
        let links = linkElements(reader)
        #expect(links.count >= 2)
        #expect(links.allSatisfy { $0.annotations.count == 1 })
        #expect(Set(links.flatMap(\.annotations).compactMap(\.target)) == [.uri("https://example.com/long")])
        #expect(reader.links.count == links.count)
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
        let data = try MarkdownPDFRenderer(options: PDFOptions(title: "Links", taggedPDF: .enabled))
            .render(markdown: "A [link](https://example.com/x) in a paragraph.\n\n- item [two](https://example.com/y)")
        #expect(PDFDocumentReader.structureIssues(in: data).isEmpty)
    }
}
