#if canImport(PDFKit)
    import Foundation
    @testable import MarkdownPDF
    import PDFKit
    import Testing

    /// The `/VisualOrder` mark is for this library's reader alone. Apple's, which Preview and VoiceOver read through,
    /// gives the same text with it and without it.
    @Suite("The right to left mark and PDFKit")
    struct VisualOrderPDFKitTests {
        static let sources = [
            "\u{0645}\u{0631}\u{062D}\u{0628}\u{0627} \u{0628}\u{0627}\u{0644}\u{0639}\u{0627}\u{0644}\u{0645}",
            "\u{0645}\u{064E}\u{0631}\u{0652}\u{062D}\u{064E}\u{0628}\u{064B}\u{0627} \u{0661}\u{0662}\u{0663}",
            "\u{0644}\u{0627} \u{0633}\u{0644}\u{0627}\u{0645}",
            "\u{05E9}\u{05B8}\u{05C1}\u{05DC}\u{05D5}\u{05B9}\u{05DD} \u{05D1}\u{05BC}",
            "abc \u{0645}\u{0631}\u{062D}\u{0628}\u{0627} 123 def",
        ]

        @Test("PDFKit reads the same text with and without the mark", arguments: sources, [false, true])
        func sameText(source: String, tagged: Bool) throws {
            let options = MarkdownPDF.Render.Options(
                embeddedFonts: .dejaVu,
                title: "Right to left",
                conformance: tagged ? .pdfUA1 : .none,
            )
            let marked = try MarkdownPDF.Render.Engine(options: options).render(markdown: source)
            let unmarked = try Self.withoutVisualOrder(marked)
            #expect(unmarked != marked)
            #expect(unmarked.count == marked.count)

            let with = try #require(PDFDocument(data: marked)?.string)
            let without = try #require(PDFDocument(data: unmarked)?.string)
            #expect(!with.isEmpty)
            #expect(Array(with.unicodeScalars) == Array(without.unicodeScalars))
        }

        /// The file with each mark and its end blanked, every other byte where it was.
        private static func withoutVisualOrder(_ data: Data) throws -> Data {
            var result = data
            let mark = Data("/VisualOrder BMC".utf8)
            while let start = result.range(of: mark) {
                var depth = 1
                var position = start.upperBound
                while depth > 0 {
                    let next = try #require(
                        ["BDC", "BMC", "EMC"]
                            .compactMap { result.range(of: Data($0.utf8), in: position ..< result.endIndex) }
                            .min { $0.lowerBound < $1.lowerBound },
                    )
                    depth += result[next] == Data("EMC".utf8) ? -1 : 1
                    position = next.upperBound
                }
                result.replaceSubrange(position - 3 ..< position, with: Data("   ".utf8))
                result.replaceSubrange(start, with: Data(repeating: 0x20, count: mark.count))
            }
            return result
        }
    }
#endif
