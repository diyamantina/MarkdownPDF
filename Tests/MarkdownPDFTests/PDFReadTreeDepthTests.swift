import Foundation
@testable import MarkdownPDF
import Testing

/// A file with a very long chain of objects is refused with an error and never ends the process.
///
/// Oracle: files built here with a chosen depth. Each is read on a thread with a 384 KB stack, as small as the one
/// of a pool thread, so a walk without a limit ends the process on the deep cases.
@Suite("PDF reader: trees and stream lengths have a depth limit")
struct PDFReadTreeDepthTests {
    enum Tree: CaseIterable {
        case pages, structure, outline

        var refusal: MarkdownPDF.Inspect.Reader.ReadError {
            let name = switch self {
            case .pages: "page tree"
            case .structure: "structure tree"
            case .outline: "outline"
            }
            return .malformed("the \(name) is deeper than 128 levels")
        }

        /// A one page file whose tree of this kind is `depth` nodes deep, the page leaf counted in the page tree.
        func file(depth: Int) -> Data {
            let page = "<< /Type /Page /Parent %P 0 R /MediaBox [0 0 10 10] >>"
            var catalog = "/Type /Catalog /Pages 2 0 R"
            var objects: [String] = []
            switch self {
            case .pages:
                // Objects 2 to depth are /Pages nodes, object depth + 1 is the page.
                for number in 2 ... depth {
                    let parent = number == 2 ? "" : "/Parent \(number - 1) 0 R "
                    objects.append("<< /Type /Pages \(parent)/Kids [\(number + 1) 0 R] /Count 1 >>")
                }
                objects.append(page.replacingOccurrences(of: "%P", with: "\(depth)"))
            case .structure, .outline:
                objects = ["<< /Type /Pages /Kids [3 0 R] /Count 1 >>", page.replacingOccurrences(of: "%P", with: "2")]
                catalog += self == .structure ? " /StructTreeRoot 4 0 R" : " /Outlines 4 0 R"
                objects.append(self == .structure ? "<< /Type /StructTreeRoot /K 5 0 R >>" : "<< /First 5 0 R >>")
                for level in 1 ... depth {
                    let below = level < depth ? "\(level + 5) 0 R" : nil
                    objects.append(
                        self == .structure
                            ? "<< /Type /StructElem /S /Div \(below.map { "/K \($0)" } ?? "") >>"
                            : "<< /Title (t) \(below.map { "/First \($0)" } ?? "") >>",
                    )
                }
            }
            return HandWrittenPDF.file(objects: ["<< \(catalog) >>"] + objects, trailer: "")
        }
    }

    private static func read(_ data: Data) async throws {
        let (results, sender) = AsyncStream.makeStream(of: Result<Void, any Error>.self)
        let thread = Thread {
            sender.yield(Result { _ = try MarkdownPDF.Inspect.Reader(data: data) })
            sender.finish()
        }
        thread.stackSize = 384 * 1024
        thread.start()
        for await result in results {
            return try result.get()
        }
        throw CocoaError(.fileReadUnknown)
    }

    @Test("a tree as deep as the limit is read", arguments: Tree.allCases)
    func atTheLimit(tree: Tree) async throws {
        try await Self.read(tree.file(depth: 128))
    }

    @Test("a tree past the limit is refused as malformed", arguments: Tree.allCases, [129, 5000])
    func pastTheLimit(tree: Tree, depth: Int) async {
        await #expect(throws: tree.refusal) {
            try await Self.read(tree.file(depth: depth))
        }
    }

    @Test("the structure check reports a page tree past the limit and returns")
    func structureCheck() {
        let issues = MarkdownPDF.Inspect.Reader.structureIssues(in: Tree.pages.file(depth: 5000))
        #expect(issues.contains { $0.message.contains("the page tree is deeper than 128 levels") })
    }

    @Test("a stream whose length needs itself is refused as malformed")
    func lengthLoop() async {
        let file = HandWrittenPDF.file(objects: [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 10 10] /Contents 4 0 R >>",
            "<< /Length 4 0 R >>\nstream\nx\nendstream",
        ], trailer: "")
        await #expect(throws: MarkdownPDF.Inspect.Reader.ReadError.self) {
            try await Self.read(file)
        }
    }
}
