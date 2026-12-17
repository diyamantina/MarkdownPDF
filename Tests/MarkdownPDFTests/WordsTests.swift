import Foundation
@testable import MarkdownPDF
import Testing

/// The words the library adds are in the language of the document (WCAG 2.2, 3.1.2). Every field of `Words` gets a mark of its own here, and
/// the file is read back: each mark is there, and no English word that nobody wrote.
@Suite("The words the library adds")
struct WordsTests {
    typealias Words = MarkdownPDF.Render.Options.Words

    /// Every field, with its name. The count is compared with the type, so that a new field cannot stay out.
    private static let fields: [(name: String, path: WritableKeyPath<Words, String> & Sendable)] = [
        ("tableOfContents", \.tableOfContents), ("index", \.index), ("footnotes", \.footnotes), ("pageOfTotal", \.pageOfTotal),
        ("done", \.done), ("notDone", \.notDone), ("image", \.image), ("remoteImage", \.remoteImage),
        ("cover", \.cover), ("coverOfTitle", \.coverOfTitle), ("coverByAuthor", \.coverByAuthor),
        ("coverOfTitleByAuthor", \.coverOfTitleByAuthor), ("diagram", \.diagram), ("pieChart", \.pieChart),
        ("doughnutChart", \.doughnutChart), ("barChart", \.barChart), ("lineChart", \.lineChart), ("scatterChart", \.scatterChart),
        ("flow", \.flow), ("flowArrow", \.flowArrow), ("progress", \.progress), ("progressCount", \.progressCount), ("note", \.note),
        ("colophon", \.colophon), ("colophonTitleByAuthor", \.colophonTitleByAuthor), ("colophonTitle", \.colophonTitle),
        ("colophonByAuthor", \.colophonByAuthor), ("colophonText", \.colophonText), ("colophonSource", \.colophonSource),
    ]

    private static let everything = """
    # 1

    2[^n] ![3](missing.png) {{index:term}}

    ![4](https://example.com/a.png)

    ![5](missing.png)

    - [x] 6
    - [ ] 7

    ```mermaid
    graph TD
    A --> B
    ```

    ```chart
    type: pie
    slice: 8 = 1
    ```

    ```chart
    type: doughnut
    slice: 8 = 1
    ```

    ```chart
    type: bar
    categories: 9, 10
    series: 11 = 1, 2
    ```

    ```chart
    type: line
    x: 9, 10
    series: 11 = 1, 2
    ```

    ```chart
    type: scatter
    series: 11 = (1,1), (2,2)
    ```

    ```tile flow
    node: a
    label: 12
    node: b
    label: 13
    edge: a -> b
    ```

    ```tile flow
    node: a
    label: 12
    ```

    ```tile progress
    value: 3
    max: 10
    ```

    ```tile callout
    body: 14
    ```

    [^n]: 15
    """

    private static func render(
        _ markdown: String,
        embedded: Bool = false,
        language: String = "en",
        words: Words? = nil,
        title: String? = "16",
        author: String? = "17",
    ) throws -> Data {
        var encoder = TestPNGEncoder(width: 50, height: 70, colorType: 2, bitDepth: 8, sample: { _, _, _ in 90 })
        encoder.compression = .stored
        encoder.filtering = .none
        let cover = MarkdownPDF.Render.Options.Cover.enabled(image: .data(encoder.encode()))
        let options = MarkdownPDF.Render.Options(
            embeddedFonts: embedded ? .dejaVu : .disabled, title: title, tableOfContents: .enabled, taggedPDF: .init(isEnabled: true, language: language),
            pageNumbers: .init(isEnabled: true, format: .ofTotal), index: .enabled, author: author, cover: cover, colophon: .enabled, words: words,
        )
        return try MarkdownPDF.Render.Engine(options: options).render(markdown: markdown)
    }

    /// All that a person sees or hears of the file: the lines, the outline, the descriptions.
    private static func said(_ data: Data) throws -> String {
        let document = try MarkdownPDF.Inspect.Reader(data: data)
        let spoken = document.structure.flatMap(\.flattened).compactMap(\.alternateText)
        return (document.pages.flatMap(\.lines) + document.outline.map(\.title) + spoken).joined(separator: "\n")
    }

    @Test("each word is written where the list says, and no English one beside it")
    func everyWord() throws {
        #expect(Mirror(reflecting: Words()).children.count == Self.fields.count)
        var words = Words()
        for (number, field) in Self.fields.enumerated() {
            // the places stay, the words go
            let places = WordPattern(words[keyPath: field.path]).pieces.compactMap {
                if case let .place(name) = $0 {
                    "{\(name)}"
                } else {
                    nil
                }
            }
            words[keyPath: field.path] = (["#\(number)#"] + places).joined(separator: " ")
        }
        let files = try [
            Self.render(Self.everything, words: words), Self.render("1", words: words, author: nil),
            Self.render("1", words: words, title: nil), Self.render("1", words: words, title: nil, author: nil),
        ]
        let said = try files.map(Self.said).joined(separator: "\n")

        for (number, field) in Self.fields.enumerated() {
            #expect(said.contains("#\(number)#"), "\(field.name) is nowhere")
        }
        let letters = said.replacingOccurrences(of: ColophonDefaultText.sourceURL, with: "")
            .components(separatedBy: CharacterSet.letters.inverted).filter { $0.count > 1 }
        #expect(Set(letters) == ["term"], "words nobody wrote")
    }

    @Test("the language of the document chooses, a region falls back to it, and one without words gets the English ones", arguments: [
        ("hr", "Bilješke"), ("hr-HR", "Bilješke"), ("HR_hr", "Bilješke"), ("hr-Latn-HR", "Bilješke"), ("en-GB", "Footnotes"), ("de-DE", "Footnotes"),
        ("hrx", "Footnotes"), ("", "Footnotes"),
    ])
    func language(tag: String, footnotes: String) throws {
        #expect(try Self.said(Self.render("a[^n]\n\n[^n]: b\n", language: tag)).contains(footnotes))
    }

    @Test("words of one's own win over the language, and titles of one's own over both")
    func own() throws {
        var words = Words.croatian
        words.footnotes = "Opaske"
        var options = MarkdownPDF.Render.Options(tableOfContents: .init(isEnabled: true, title: "Popis"), words: words)
        options.taggedPDF.language = "en"
        let said = try Self.said(MarkdownPDF.Render.Engine(options: options).render(markdown: "# A\n\na[^n]\n\n[^n]: b\n"))

        #expect(said.contains("Opaske") && said.contains("Popis"))
        #expect(!said.contains("Footnotes") && !said.contains("Sadržaj"))
    }

    @Test("every Croatian word differs from the English one and keeps its places", arguments: fields.indices)
    func croatian(index: Int) {
        let field = Self.fields[index]
        let english = Words.english[keyPath: field.path]
        let croatian = Words.croatian[keyPath: field.path]
        let places = { (text: String) in
            Set(WordPattern(text).pieces.compactMap {
                if case let .place(name) = $0 {
                    name
                } else {
                    nil
                }
            })
        }

        #expect(croatian != english || field.name == "colophonTitle")
        #expect(places(croatian) == places(english))
    }

    @Test("a Croatian document has every word on its pages, in the base fonts and in embedded ones", arguments: [false, true])
    func croatianPage(embedded: Bool) throws {
        let data = try Self.render(Self.everything, embedded: embedded, language: "hr")
        let said = try Self.said(data)

        for word in ["Sadržaj", "Bilješke", "[Slika: 5]", "[Slika s weba: 4]", "Stranica 2 od", "3 od 10 (30 %)", "Napomena", "Kazalo", "Kolofon"] {
            #expect(said.contains(word), "\(word)")
        }
        for word in ["gotovo", "nije gotovo", "Naslovnica: 16, 17", "Kružni grafikon", "Stupčasti grafikon", "Raspršeni grafikon", "12 → 13", "Tijek"] {
            #expect(said.contains(word), "\(word)")
        }
        try PDFValidation.requireSoundStructure(data, name: "words-croatian-\(embedded ? "embedded" : "base")")
        try PDFValidation.writeArtifact(data, name: "words-croatian-\(embedded ? "embedded" : "base").pdf")
    }

    @Test("a pattern is read once: braces in a value stay, and so does a place without a value")
    func pattern() {
        #expect(WordPattern("{a} by {b}").filled(["a": "{b}", "b": "x"]) == "{b} by x")
        #expect(WordPattern("{a} {c}").filled(["a": "1"]) == "1 {c}")
        #expect(WordPattern("").filled([:]).isEmpty)
        #expect(WordPattern("a { b").filled(["b": "x"]) == "a { b")
        #expect(WordPattern("a } {b}").filled(["b": "x"]) == "a } x")
    }
}
