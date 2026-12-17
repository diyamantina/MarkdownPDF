import Foundation
@testable import MarkdownPDF
@testable import MarkdownPDFCode
import Testing

/// The look of code that was judged by eye on 17 December 2026 and found good. A change here is a change of that look: it needs the same eye again, on a page
/// drawn before and one drawn after. The page is Fixtures/code-in-colour/page.md.
@Suite("The approved look of code")
struct CodeApprovedLookTests {
    @Test("the colours for paper")
    func colours() {
        let approved: [MarkdownPDF.Code.Kind: [Double]] = [
            .text: [0, 0, 0],
            .keyword: [0.05, 0.2, 0.55],
            .type: [0, 0.36, 0.42],
            .function: [0.1, 0.34, 0.62],
            .identifier: [0, 0, 0],
            .property: [0.36, 0.3, 0],
            .attribute: [0.48, 0.1, 0.42],
            .string: [0.5, 0.18, 0.05],
            .number: [0.34, 0.18, 0.55],
            .literal: [0.34, 0.18, 0.55],
            .comment: [0.28, 0.38, 0.28],
            .operatorToken: [0.18, 0.22, 0.26],
            .punctuation: [0.2, 0.2, 0.2],
            .inserted: [0, 0.36, 0.12],
            .deleted: [0.6, 0.08, 0.08],
        ]
        #expect(approved.count == MarkdownPDF.Code.Kind.allCases.count)
        let theme = MarkdownPDF.Render.Options.CodeSyntaxTheme.default
        for (kind, value) in approved {
            let color = theme.color(for: kind)
            #expect([color.red, color.green, color.blue] == value, "\(kind)")
        }
    }

    @Test("how heavy a keyword is, and how far a comment leans")
    func letters() {
        #expect(PDFTextRun.Lettering.outline == 0.03)
        #expect(PDFTextRun.Lettering.slant == 0.2126)
        for kind in MarkdownPDF.Code.Kind.allCases {
            #expect(CodeColours.lettering(of: kind) == (kind == .keyword ? .bold : kind == .comment ? .slanted : .plain), "\(kind)")
        }
    }

    /// What each piece of the page is, one line for each, against the list that was kept when the page was approved.
    @Test("the kinds on the approved page")
    func page() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/code-in-colour")
        let page = try String(contentsOf: folder.appendingPathComponent("page.md"), encoding: .utf8)
        var lines: [String] = []
        for case let .codeBlock(info, code) in MarkdownPDF.Input.Parser().parse(page).blocks {
            lines.append("## \(info ?? "")")
            guard let language = MarkdownPDF.Code.Language(hint: info) else {
                continue
            }
            let bytes = Array(code.utf8)
            for piece in MarkdownPDF.Code.Lexer.pieces(of: code, in: language) where piece.kind != .text {
                lines.append("\(piece.kind)\t\(String(decoding: bytes[piece.range], as: UTF8.self).replacing("\n", with: "\\n"))")
            }
        }
        let kinds = lines.joined(separator: "\n") + "\n"
        if let path = ProcessInfo.processInfo.environment["CODE_KINDS_OUT"] {
            try kinds.write(toFile: path, atomically: true, encoding: .utf8)
        }
        #expect(try kinds == String(contentsOf: folder.appendingPathComponent("kinds.txt"), encoding: .utf8))
    }
}
