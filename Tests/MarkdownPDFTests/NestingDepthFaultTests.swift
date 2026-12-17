import Foundation
@testable import MarkdownPDF
import Testing

// The compiler of the Linux image knows no test that ends its process.
#if compiler(>=6.2) && (os(macOS) || os(Linux))
    /// The planted fault of the nesting tests: without the layout's limit the same document ends the process on the same stack. Both renderings run
    /// in a process of their own, so that the fault ends that one and not the tests.
    @Suite("Nesting depth: without the limit the process ends")
    struct NestingDepthFaultTests {
        @Test("a list of 10,000 levels on one line ends the process when the layout has no limit")
        func withoutTheLimit() async {
            await #expect(processExitsWith: .failure) {
                NestingDepthFaultTests.render(limit: .max)
            }
        }

        @Test("the same list on the same stack renders with the limit")
        func withTheLimit() async {
            await #expect(processExitsWith: .success) {
                NestingDepthFaultTests.render(limit: Layout.maximumContainerDepth)
            }
        }

        /// Renders on a thread of 384 KB, the stack of `NestingDepthTests`, and leaves with 0. With the limit it leaves with 1 when no PDF came out;
        /// without it an error is no proof, only a process that ended is.
        private static func render(limit: Int) {
            let markdown = "Nested list.\n\n" + String(repeating: "- ", count: 10000) + "bottom\n"
            let thread = Thread {
                let data = Layout.$maximumContainerDepth.withValue(limit) {
                    try? MarkdownPDF.Render.Engine().render(markdown: markdown)
                }
                exit(data != nil || limit == .max ? EXIT_SUCCESS : EXIT_FAILURE)
            }
            thread.stackSize = 384 * 1024
            thread.start()
            while true {
                Thread.sleep(forTimeInterval: 1)
            }
        }
    }
#endif
