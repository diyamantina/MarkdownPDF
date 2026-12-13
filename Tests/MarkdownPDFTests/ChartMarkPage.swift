import Foundation
@testable import MarkdownPDF

/// The marks, the gridlines and the axis lines of the one chart of a page, read back from the bytes of the file, and its text runs as the
/// library's reader places them. Nothing here uses the functions that placed them.
struct ChartMarkPage {
    struct Point: Equatable {
        var x: Double
        var y: Double
    }

    struct Mark {
        /// The index of the palette colour it is filled with, which is the index of its series.
        var series: Int
        /// `x`, `y`, `width`, `height` of a rectangle, or `nil` for a path.
        var rectangle: (x: Double, y: Double, width: Double, height: Double)?
        /// The end points of the segments of a path.
        var points: [Point]
        var curves: Int
    }

    /// The colours series are drawn in, in the order of the series.
    private static let palette = ["0.11 0.47 0.71", "0.89 0.47 0.2", "0.2 0.63 0.17"]

    var marks: [Mark] = []
    /// The stroked paths of one width, each the list of its points.
    var strokes: [(width: Double, points: [Point])] = []
    var runs: [MarkdownPDF.Inspect.Reader.TextRun] = []

    init(markdown: String) throws {
        let data = try MarkdownPDF.Render.Engine().render(markdown: markdown)
        runs = try MarkdownPDF.Inspect.Reader(data: data).pages.flatMap(\.runs)
        for stream in PDFInspector(data).streams {
            read(stream.body)
        }
    }

    private mutating func read(_ body: String) {
        var operands: [Double] = []
        var fill = ""
        var width = 1.0
        var rectangle: (x: Double, y: Double, width: Double, height: Double)?
        var points: [Point] = []
        var curves = 0
        for token in body.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            if let number = Double(token) {
                operands.append(number)
                continue
            }
            let last = operands
            switch token {
            case "rg" where last.count >= 3:
                fill = last.suffix(3).map { "\((($0 * 100).rounded()) / 100)" }.joined(separator: " ")
            case "w" where !last.isEmpty:
                width = last[last.count - 1]
            case "re" where last.count >= 4:
                rectangle = (last[last.count - 4], last[last.count - 3], last[last.count - 2], last[last.count - 1])
            case "m" where last.count >= 2, "l" where last.count >= 2:
                points.append(Point(x: last[last.count - 2], y: last[last.count - 1]))
            case "c" where last.count >= 6:
                points.append(Point(x: last[last.count - 2], y: last[last.count - 1]))
                curves += 1
            case "f", "f*", "b", "B", "S", "s", "n":
                if token != "S", token != "s", token != "n", let series = Self.palette.firstIndex(of: fill) {
                    marks.append(Mark(series: series, rectangle: rectangle, points: points, curves: curves))
                }
                if token == "S" {
                    strokes.append((width, points))
                }
                rectangle = nil
                points = []
                curves = 0
            default:
                break
            }
            operands.removeAll()
        }
    }
}
