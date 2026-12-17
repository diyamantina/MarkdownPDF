import Foundation
@testable import MarkdownPDF
import Testing
#if canImport(PDFKit)
    import PDFKit
#endif

/// The state of a task is content (WCAG 2.2, 1.1.1 and 1.3.1): the text of the page tells a done task from an open one, and in a tagged PDF
/// the label of the item says it in words. The box looks as before. The answer key is the library's own reader.
@Suite("The box of a task says its state")
struct PDFTaskBoxTests {
    private static let source = "- [x] alpha\n- [ ] beta\n  - [X] gamma\n- delta\n\n1. [ ] epsilon\n"

    /// No embedded face, and the bundled ones for every role.
    enum Faces: CaseIterable {
        case standard
        case embedded
    }

    private func render(_ markdown: String, faces: Faces = .standard, tagged: Bool = false) throws -> Data {
        try MarkdownPDF.Render.Engine(options: .init(embeddedFonts: faces == .embedded ? .dejaVu : .init(), taggedPDF: tagged ? .enabled : .disabled)).render(markdown: markdown)
    }

    @Test("the text of the page has the state before each task, as Markdown writes it", arguments: Faces.allCases)
    func text(faces: Faces) throws {
        let pages = try MarkdownPDF.Inspect.Reader(data: render(Self.source, faces: faces)).pages
        let lines = pages.flatMap(\.lines)

        #expect(lines.count == 5)
        #expect(lines.last == "1. [ ] epsilon")
        #expect(lines.prefix(3) == ["[x] alpha", "[ ] beta", "[x] gamma"])
        #expect(lines.dropFirst(3).first?.hasSuffix("delta") == true)
        #expect(lines.allSatisfy { !$0.contains("delta") || !$0.contains("[") })
    }

    @Test("the label of a task says its state in words, and the label of a bullet says nothing", arguments: Faces.allCases)
    func label(faces: Faces) throws {
        let data = try render(Self.source, faces: faces, tagged: true)
        let labels = try MarkdownPDF.Inspect.Reader(data: data).structure.flatMap(\.flattened).filter { $0.type == "Lbl" }

        #expect(labels.prefix(4).map(\.alternateText) == ["done", "not done", "done", nil])
        #expect(labels.count == 5 && labels.last?.alternateText == "1. not done")
        #expect(labels.prefix(4).allSatisfy { $0.markedContentCount == 1 })
        #expect(PDFInspector(data).canonicalStructureIssues().isEmpty)
        try PDFValidation.requireSoundStructure(data, name: "task-box-\(faces)")
        try PDFValidation.writeArtifact(data, name: "task-box-\(faces).pdf")
    }

    @Test("the text under the box paints nothing, and the painting after it is as before")
    func paintsNothing() throws {
        let content = try PDFInspector(render("- [x] alpha\n")).streams.map(\.body).joined(separator: "\n")

        #expect(content.contains("BT 3 Tr /F1 11 Tf"))
        #expect(content.contains("([x]) Tj 0 Tr ET"))
        #expect(content.components(separatedBy: " re S").count == 2)
    }

    #if canImport(PDFKit)
        @Test("the reader of the system finds the state too", arguments: Faces.allCases)
        func textInPDFKit(faces: Faces) throws {
            let document = try #require(PDFDocument(data: render(Self.source, faces: faces)))
            let lines = (document.string ?? "").split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }

            #expect(lines.prefix(3) == ["[x] alpha", "[ ] beta", "[x] gamma"])
        }
    #endif

    @Test("a face without the characters keeps the box and loses only its text")
    func withoutCharacters() throws {
        let face = SyntheticTrueTypeFont.data(glyphProfile: .latinWitness, includeGlyphOutlines: true)
        let options = MarkdownPDF.Render.Options(embeddedFonts: .allRoles(.init(data: face, baseName: "Witness")))
        let data = try MarkdownPDF.Render.Engine(options: options).render(markdown: "- [x] WIDE\n")
        let content = PDFInspector(data).streams.map(\.body).joined(separator: "\n")

        #expect(content.contains(" re S"))
        #expect(!content.contains("3 Tr"))
    }
}
