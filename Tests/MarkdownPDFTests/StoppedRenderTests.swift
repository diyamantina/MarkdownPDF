import Foundation
import MarkdownPDF
import Testing

/// A render that runs in a cancelled task ends with `CancellationError`.
@Suite("A render can be stopped")
struct StoppedRenderTests {
    /// Text of some hundred pages, with letters beyond ASCII, so that every stage of a render has work.
    private let long = (1 ... 1500)
        .map { "## Part \($0)\n\nThe tide of Šibenik came in, and *nobody* in the harbour wrote it down until the lamps were lit again.\n\n- one\n- two" }
        .joined(separator: "\n\n")

    @Test("one that is cancelled before it begins does nothing", arguments: [false, true])
    func before(report: Bool) async {
        let task = Task.detached {
            withUnsafeCurrentTask { $0?.cancel() }
            let engine = MarkdownPDF.Render.Engine()
            return try report ? engine.renderWithReport(markdown: "Text.").data : engine.render(markdown: "Text.")
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test("one that is cancelled on the way ends without a document")
    func onTheWay() async {
        let long = long, begun = DispatchSemaphore(value: 0)
        let task = Task.detached {
            begun.signal()
            return try MarkdownPDF.Render.Engine().renderWithReport(markdown: long).data
        }
        // From a thread of its own: the ones that run tasks can all be busy with other tests until this render is through.
        Thread {
            begun.wait()
            Thread.sleep(forTimeInterval: 0.02)
            task.cancel()
        }.start()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
