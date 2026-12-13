import Foundation
@testable import MarkdownPDF
import Testing

/// A URI action holds 7-bit ASCII (ISO 32000-1, 12.6.4.7). A link whose address has a non-ASCII character is written with that character
/// percent-encoded as UTF-8; the text shown on the page stays as written. The reader's text of the action is the oracle: it must be the
/// expected ASCII string, with no byte above 0x7F.
@Suite("Link URI actions are 7-bit ASCII")
struct LinkURIEncodingTests {
    private func uris(of markdown: String) throws -> [String] {
        let data = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Links")).render(markdown: markdown)
        return try MarkdownPDF.Inspect.Reader(data: data).links.compactMap { link in
            guard case let .uri(address) = link.target else {
                return nil
            }
            return address
        }
    }

    @Test("A non-ASCII address is written percent-encoded as UTF-8", arguments: [
        ("https://example.com/caf\u{00E9}", "https://example.com/caf%C3%A9"),
        ("https://example.com/\u{010D}\u{0107}", "https://example.com/%C4%8D%C4%87"),
        ("https://example.com/\u{20AC}", "https://example.com/%E2%82%AC"),
        ("https://example.com/\u{1F680}", "https://example.com/%F0%9F%9A%80"),
    ])
    func encodesNonASCII(address: String, expected: String) throws {
        let found = try uris(of: "[link](\(address))")
        #expect(found == [expected])
        #expect(found.allSatisfy { $0.unicodeScalars.allSatisfy { $0.value < 0x80 } })
    }

    /// The address of the TileDown report, without its parentheses: an inline link destination with parentheses is cut by the parser (the
    /// issue file `2026-12-07-inline-link-destination-with-parentheses-or-angle-brackets`), which is a different defect from the encoding.
    @Test("An existing %20 is kept and only the letter is encoded")
    func addressOfTheReport() throws {
        let found = try uris(of: "[link](https://example.com/docs/blog/caf\u{00E9}%20x/)")
        #expect(found == ["https://example.com/docs/blog/caf%C3%A9%20x/"])
    }

    @Test("An address that is already ASCII, percent-encoded or not, is written as it is", arguments: [
        "https://example.com/a%C3%A9b",
        "https://example.com/plain/path?x=1&y=2#frag",
        "https://example.com/a_b_c",
    ])
    func asciiUnchanged(address: String) throws {
        let found = try uris(of: "[link](\(address))")
        #expect(found == [address])
    }

    @Test("A very long non-ASCII address keeps every character")
    func longAddress() throws {
        let address = "https://example.com/" + String(repeating: "\u{00E9}/", count: 500) + "end"
        let expected = "https://example.com/" + String(repeating: "%C3%A9/", count: 500) + "end"
        let found = try uris(of: "[x](\(address))")
        #expect(found == [expected])
    }

    /// The control: the check can fail. The old Latin-1 byte reads back as the letter, not as the encoded text.
    @Test("A planted wrong expectation is seen")
    func plantedWrongExpectation() throws {
        let found = try uris(of: "[link](https://example.com/caf\u{00E9})")
        #expect(found != ["https://example.com/caf\u{00E9}"])
    }

    @Test("The text shown on the page stays as written")
    func visibleTextUnchanged() throws {
        let data = try MarkdownPDF.Render.Engine(options: MarkdownPDF.Render.Options(title: "Links")).render(markdown: "[caf\u{00E9}](https://example.com/caf\u{00E9})")
        let text = try MarkdownPDF.Inspect.Reader(data: data).pages.map(\.text).joined()
        #expect(text.contains("caf\u{00E9}"))
    }
}
