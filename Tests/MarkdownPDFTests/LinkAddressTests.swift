import Foundation
@testable import MarkdownPDF
import Testing

/// Which addresses are links. What would run something is no link in any part of a document, and its words are drawn as text.
@Suite("Addresses that may be links")
struct LinkAddressTests {
    private static let refused = [
        "javascript:alert(1)", "JavaScript:alert(1)", "vbscript:a", "VBScript:a", "data:text/html,a", "Data:,a", "java\nscript:a", "java\tscript:a", " javascript:a",
        "javascript :a", "\u{1}javascript:a", "java\u{AD}script:a", "\u{200B}javascript:a", "\u{FEFF}data:,a", "java\u{85}script:a", "\u{A0}javascript:a",
    ]
    private static let allowed = [
        "https://a.b", "http://a.b/javascript:c", "mailto:a@b.c", "doc:Article", "tel:1", "file:///a", "#javascript:", "a.md", "/data:", "javascripts:a", "database:a",
        "xjavascript:a", "javascript", "data", "?data:a", "\u{435}data:a", "ftp://a", "x-app://a",
    ]

    private func pdf(_ markdown: String, tagged: Bool = false) throws -> Data {
        try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(taggedPDF: tagged ? .enabled : .disabled)).render(markdown: markdown)
    }

    private func read(_ markdown: String, tagged: Bool = false) throws -> MarkdownPDF.Inspect.Reader {
        try MarkdownPDF.Inspect.Reader(data: pdf(markdown, tagged: tagged))
    }

    /// The colours text is drawn in.
    private func colours(_ markdown: String) throws -> Set<String> {
        let lines = try String(decoding: pdf(markdown), as: UTF8.self).split(separator: "\n")
        return Set(lines.flatMap { $0.matches(of: #/[0-9.]+ [0-9.]+ [0-9.]+ rg/#).map { String($0.output) } })
    }

    @Test("the rule refuses them", arguments: refused)
    func refuses(_ address: String) {
        #expect(address.linkAddress == nil)
        #expect(PDFTextRun(text: "a", font: .helvetica, size: 11, linkDestination: address).linkDestination == nil)
        var run = PDFTextRun(text: "a", font: .helvetica, size: 11)
        run.linkDestination = address
        #expect(run.linkDestination == nil)
    }

    @Test("the rule lets every other address be", arguments: allowed)
    func allows(_ address: String) {
        #expect(address.linkAddress == address)
    }

    @Test("such a link is drawn as text, with no link and no link element", arguments: [
        "a [b](javascript:c) d", "a [b](<java\tscript:c>) d", "a [b](javascript&colon;c) d", "a [b](&#106;avascript:c) d", "a [b](java&NewLine;script:c) d",
        "a [b][n] d\n\n[n]: JavaScript:c", "a [b](data:text/html,c) d", "a [b](javascript\\:c) d",
    ], [true, false])
    func text(_ markdown: String, _ tagged: Bool) throws {
        let reader = try read(markdown, tagged: tagged)
        let plain = try read("a b d", tagged: tagged)
        #expect(reader.links.isEmpty)
        #expect(reader.structure.flatMap(\.flattened).allSatisfy { $0.type != "Link" })
        #expect(reader.pages.map(\.words) == plain.pages.map(\.words))
        #expect(try colours(markdown) == colours("a b d"))
        #expect(try colours("a [b](c) d") != colours("a b d"))
        #expect(reader.pages.first?.text == "a b d")
    }

    @Test("an address in angle brackets is a link when it leads somewhere, and stands as it is written when not")
    func autolink() throws {
        let reader = try read("a <javascript:c> <doc:Article> <https://a.b> <std::vector> <Key:Value> <TEL:1> <my-app://x> <b@c.de> [Open](my-app:1)")
        #expect(reader.links.map(\.target) == [.uri("https://a.b"), .uri("TEL:1"), .uri("my-app://x"), .uri("mailto:b@c.de"), .uri("my-app:1")])
        #expect(reader.pages.first?.text == "a <javascript:c> <doc:Article> https://a.b <std::vector> <Key:Value> TEL:1 my-app://x b@c.de Open")
        #expect(try colours("a <doc:Article>") == colours("a b"))
        let outline = try read("# a <std::vector> <https://a.b>").outline
        #expect(outline.map(\.title) == ["a <std::vector> https://a.b"])
    }

    @Test("what would run something is no link in a picture, in angle brackets or by reference, however it is written", arguments: [
        "javascript&colon;c", "javascript&#58;c", "javascript&#x3A;c", "javascript&#x3a;c", "&#106;avascript:c", "&#x6A;avascript:c", "java&Tab;script:c", "java&#10;script:c",
    ])
    func forms(_ address: String) throws {
        for markdown in ["[b](\(address))", "[b](<\(address)>)", "[![b](p.png)](\(address))", "![b](\(address))", "<\(address)>", "[b]\n\n[b]: \(address)"] {
            for tagged in [true, false] {
                #expect(try read("a \(markdown)", tagged: tagged).links.isEmpty, "\(markdown)")
                #expect(try !String(decoding: pdf("a \(markdown)", tagged: tagged), as: UTF8.self).contains("/URI"), "\(markdown)")
            }
        }
    }

    @Test("tiles and pictures follow the same rule")
    func tilesAndPictures() throws {
        for address in ["javascript:a", "https://a.b"] {
            let picture = "data:image/svg+xml,x"
            let reader = try read("[![b](\(picture))](\(address))\n\n```tile cta\ntitle: T\nprimary: [P](\(address))\n```\n\n```tile cards\ncard: C\nlink: \(address)\n```")
            #expect(reader.links.count == (address == "https://a.b" ? 3 : 0), "\(reader.links.map(\.target))")
            #expect(try #require(reader.pages.first).words.suffix(3).map(\.text) == ["T", "P", "C"])
        }
    }

    @Test("a tag written with names is the text of a tag", arguments: [true, false])
    func script(_ tagged: Bool) throws {
        let reader = try read(
            "# &lt;script&gt;\n\nA &lt;script&gt;alert(1)&lt;/script&gt; &amp;lt; &copy; `&lt;`\n\n- &lt;br&gt;\n\n| &lt;b&gt; |\n|---|\n| &amp; |",
            tagged: tagged,
        )
        let text = try #require(reader.pages.first).text
        for part in ["<script>", "A <script>alert(1)</script> &lt; \u{A9} &lt;", "<br>", "<b>", "&"] {
            #expect(text.contains(part), "\(part) in \(text)")
        }
    }

    @Test("a line end, a tab or a number of no character stops nothing", arguments: ["a&#10;&#10;b", "a&Tab;b", "a&#0;b", "a&#1;b", "a&#xFFFE;b", "a&#x202E;b"])
    func controls(_ markdown: String) throws {
        let text = try #require(read(markdown).pages.first).text
        #expect(text.hasPrefix("a") && text.hasSuffix("b"), "\(text)")
    }
}
