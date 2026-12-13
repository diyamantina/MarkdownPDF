import Foundation
@testable import MarkdownPDF
import Testing

/// A file whose objects nest arrays or dictionaries too deeply is refused with an error and never ends the process.
///
/// Each case reads on a thread with a 384 KB stack, as small as the one of a pool thread (see `NestingDepthTests`),
/// so a reader that recurses without a limit ends the process on the deep cases.
@Suite("PDF reader: nested arrays and dictionaries have a depth limit")
struct PDFReadNestingTests {
    enum Shape: CaseIterable {
        case arrays, dictionaries, mixed

        /// An object nested `depth` containers deep around the number 7.
        func source(depth: Int) -> [UInt8] {
            var opening = ""
            var closing = ""
            for level in 0 ..< depth {
                let isArray = self == .arrays || (self == .mixed && level.isMultiple(of: 2))
                opening += isArray ? "[" : "<</K "
                closing = (isArray ? "]" : ">>") + closing
            }
            return Array("\(opening)7\(closing)".utf8)
        }
    }

    private static func onSmallStack<Value: Sendable>(_ work: @escaping @Sendable () throws -> Value) async throws -> Value {
        let (results, sender) = AsyncStream.makeStream(of: Result<Value, any Error>.self)
        let thread = Thread {
            sender.yield(Result { try work() })
            sender.finish()
        }
        thread.stackSize = 384 * 1024
        thread.start()
        for await result in results {
            return try result.get()
        }
        throw CocoaError(.fileReadUnknown)
    }

    private static func read(_ shape: Shape, depth: Int) async throws {
        let bytes = shape.source(depth: depth)
        try await onSmallStack {
            var scanner = PDFReadScanner(bytes)
            _ = try scanner.value()
        }
    }

    @Test("an object nested up to the limit is read", arguments: Shape.allCases)
    func atTheLimit(shape: Shape) async throws {
        try await Self.read(shape, depth: 64)
    }

    @Test("an object nested past the limit is refused as malformed", arguments: Shape.allCases, [65, 100_000])
    func pastTheLimit(shape: Shape, depth: Int) async {
        await #expect(throws: MarkdownPDF.Inspect.Reader.ReadError.malformed("arrays and dictionaries nest deeper than 64 levels")) {
            try await Self.read(shape, depth: depth)
        }
    }

    @Test("an operand of a content stream has the same limit")
    func contentStreamOperand() async {
        let bytes = Shape.arrays.source(depth: 100_000) + Array(" TJ".utf8)
        await #expect(throws: MarkdownPDF.Inspect.Reader.ReadError.malformed("arrays and dictionaries nest deeper than 64 levels")) {
            try await Self.onSmallStack {
                var scanner = PDFReadScanner(bytes)
                _ = try scanner.nextOperation()
            }
        }
    }

    @Test("containers side by side do not add to the depth")
    func siblings() throws {
        let many = "[" + String(repeating: "[[]] <</K []>> ", count: 200) + "]"
        var scanner = PDFReadScanner(Array(many.utf8))
        #expect(try scanner.value().array?.count == 400)
    }
}
