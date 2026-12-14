import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// One page, in reading order of the content stream.
    struct Page: Equatable, Sendable {
        /// The media box size, in points.
        public var size: MarkdownPDF.Render.Options.PageSize
        /// Every piece of text, in the order it was drawn.
        public var runs: [TextRun]
        /// The link annotations of the page.
        public var links: [Link]
        /// The text as words, each with its box, in the order they were drawn.
        public var words: [Word]

        /// The text as lines: runs drawn one after another on one baseline are joined,
        /// with a space where a run starts clear of the end of the one before it (a
        /// list marker and its item, two cells of a table row), and each line is
        /// trimmed of the spaces at its ends.
        public var lines: [String] {
            var lines: [String] = []
            var current = ""
            var baseline: Double?
            var size = 0.0
            var end = 0.0
            var start = 0.0
            for run in runs {
                defer {
                    end = run.x + run.width
                    start = run.x
                }
                if let line = baseline, abs(run.y - line) <= max(size, run.fontSize) * 0.5 {
                    // A right-to-left letter drawn just left of the one before it goes on with its word.
                    let leftward = PDFReadWords.isRightToLeft(run.text.first) && PDFReadWords.isRightToLeft(current.last)
                        && abs(run.x + run.width - start) <= run.fontSize * 0.2
                    let apart = !leftward && (run.x - end > run.fontSize * 0.2 || run.x < end - run.fontSize * 0.2)
                    if apart, current.last != " ", run.text.first != " " {
                        current += " "
                    }
                    current += run.text
                } else {
                    if baseline != nil {
                        lines.append(current)
                    }
                    current = run.text
                    baseline = run.y
                }
                size = run.fontSize
            }
            if baseline != nil {
                lines.append(current)
            }
            return lines.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }

        /// The lines joined by line feeds.
        public var text: String {
            lines.joined(separator: "\n")
        }
    }
}
