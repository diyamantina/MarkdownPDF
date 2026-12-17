import Foundation
import MarkdownPDF
import Testing

/// A note whose text is on no page is named in the report of the render.
@Suite("The report names every note that is not drawn")
struct LostNoteReportTests {
    private typealias LostNote = MarkdownPDF.Render.Report.LostNote

    private func lost(_ sources: String..., options: MarkdownPDF.Render.Options = .init()) throws -> [LostNote] {
        try MarkdownPDF.Render.Engine(options: options)
            .renderWithReport(sources: sources.map { MarkdownPDF.Input.Source(markdown: $0) }).report.lostNotes
    }

    /// Swift evolution, proposal 0431: the number 4 is given twice, far apart, and the second note has several paragraphs and code.
    private let twoNotesNumberedFour = """
    The context is not known to be isolated.[^4]

    [^4]: The reasoning here is as follows. All functions are sendable.

    It begins by calling another function.[^3]

    [^3]: This optimization changes nothing.

    It returns before anything that requires isolation.[^4]

    [^4]: This sort of guarantee is important when working with a queue.

        ```swift
        func handleEvent(event: Event) {}
        ```

        Each queue will execute its stage in the same order.
    """

    @Test("the second note of one label, with its label, its place and its first words")
    func secondNoteOfOneLabel() throws {
        let output = try MarkdownPDF.Render.Engine().renderWithReport(markdown: twoNotesNumberedFour)
        let expected = LostNote(reason: .labelIsTaken, label: "4", source: 1, position: 3, opening: "This sort of guarantee is important when working…")
        #expect(output.report.lostNotes == [expected])
        #expect(!output.report.isEmpty)
        let text = try MarkdownPDF.Inspect.Reader(data: output.data).pages.map(\.text).joined(separator: " ")
        #expect(text.contains("reasoning"))
        #expect(!text.contains("guarantee"))
        #expect(expected.sentence == "The note [^4] that begins \"This sort of guarantee is important when working…\" is not in the document "
            + "(note 3 of source 1): an earlier note has the same label.")
    }

    @Test("labels are the same without regard to case, as the references read them")
    func caseOfLabels() throws {
        #expect(try lost("a[^N]\n\n[^n]: One.\n\n[^N]: Two.").map(\.opening) == ["Two."])
    }

    @Test("a note that only another note refers to is drawn, with the next number, and the two can refer to each other")
    func referredToByANote() throws {
        let output = try MarkdownPDF.Render.Engine().renderWithReport(markdown: "Text.[^b] More.[^c]\n\n[^b]: See.[^a]\n\n[^a]: Alone.[^b]\n\n[^c]: Last.")
        #expect(output.report.lostNotes.isEmpty)
        let text = try MarkdownPDF.Inspect.Reader(data: output.data).pages.map(\.text).joined(separator: "\n")
        let places = ["See.", "Last.", "Alone."].map { text.range(of: $0)?.lowerBound }
        #expect(places.allSatisfy { $0 != nil })
        #expect(places.compactMap(\.self) == places.compactMap(\.self).sorted())
        #expect(text.contains("3."))
    }

    @Test("a note that nothing refers to, or only itself", arguments: ["Text.\n\n[^a]: Alone.", "Text.\n\n[^a]: Alone.[^a]"])
    func notReferenced(markdown: String) throws {
        let notes = try lost(markdown)
        #expect(notes.map(\.reason) == [.notReferenced])
        #expect(notes.map(\.opening) == ["Alone."])
    }

    @Test("notes in a quote and in a list are counted in reading order")
    func nested() throws {
        let notes = try lost("a[^1]\n\n> [^1]: In the quote.\n\n- item\n\n  [^1]: In the list.\n\n[^1]: Last.")
        #expect(notes.map(\.position) == [2, 3])
        #expect(notes.map(\.opening) == ["In the list.", "Last."])
    }

    @Test("the same label in two sources is two notes, and a source is named by its position")
    func sources() throws {
        #expect(try lost("a[^1]\n\n[^1]: One.", "b[^1]\n\n[^1]: Two.").isEmpty)
        #expect(try lost("a[^1]\n\n[^1]: One.", "b[^1]\n\n[^1]: Two.\n\n[^1]: Three.").map(\.source) == [2])
    }

    @Test("a document whose notes are all drawn has an empty report, and the bytes are those of a plain render")
    func nothingLost() throws {
        let markdown = "a[^1] b[^2]\n\n[^1]: One.\n\n[^2]: Two."
        #expect(try MarkdownPDF.Render.Engine().renderWithReport(markdown: markdown).report.isEmpty)
        let plain = try MarkdownPDF.Render.Engine().render(markdown: twoNotesNumberedFour)
        #expect(try MarkdownPDF.Render.Engine().renderWithReport(markdown: twoNotesNumberedFour).data == plain)
    }

    @Test("the advice is for what is in the report")
    func advice() throws {
        func advice(_ report: MarkdownPDF.Render.Report) throws -> String {
            try #require(MarkdownPDF.Render.Failure.undrawnCharacters(report).recoverySuggestion)
        }
        let taken = LostNote(reason: .labelIsTaken, label: "4", source: 1, position: 2, opening: "a")
        let alone = LostNote(reason: .notReferenced, label: "5", source: 1, position: 3, opening: "b")
        let read = "Or leave PDFOptions.undrawnCharacters at .report and read the list."
        #expect(try advice(.init(lostNotes: [taken]))
            == "Give the second note a label of its own, and the reference that belongs to it the same. \(read)")
        #expect(try advice(.init(lostNotes: [alone])) == "Refer to the note in the text, or take it out. \(read)")
        let character = MarkdownPDF.Render.Report.Character(text: "\u{2713}", codePoints: [0x2713], reason: .noEmbeddedFace, count: 1)
        let fonts = try advice(.init(undrawn: [character]))
        #expect(fonts.hasPrefix("Ship the resource bundle"))
        #expect(!fonts.contains("note"))
        #expect(try advice(.init(undrawn: [character], lostNotes: [taken, alone])).contains("take it out"))
    }

    @Test("a render that is told to fail says which note")
    func fails() throws {
        var options = MarkdownPDF.Render.Options()
        options.undrawnCharacters = .fail
        do {
            _ = try MarkdownPDF.Render.Engine(options: options).render(markdown: twoNotesNumberedFour)
            Issue.record("the render did not fail")
        } catch let failure as MarkdownPDF.Render.Failure {
            #expect(failure.errorDescription?.hasPrefix("The note [^4] that begins") == true, Comment(rawValue: failure.errorDescription ?? ""))
        }
    }
}
