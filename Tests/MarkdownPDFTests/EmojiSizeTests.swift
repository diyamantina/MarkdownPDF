import Foundation
@testable import MarkdownPDF
import Testing

/// The answer key is the face itself: a point of a layer stands at its font units times the text size over the units per em. What the page draws
/// is read from its own commands, the matrix applied to each point, so the test does not depend on where the scale is written.
@Suite("Colour emoji are drawn at their size")
struct EmojiSizeTests {
    /// Every point the path operators of the page name, after the matrix in force.
    private func drawnPoints(_ commands: String) throws -> [(x: Double, y: Double)] {
        var matrix = [1.0, 0, 0, 1, 0, 0]
        var saved: [[Double]] = []
        var numbers: [Double] = []
        var points: [(x: Double, y: Double)] = []
        for word in commands.split(whereSeparator: \.isWhitespace) {
            if let number = Double(word) {
                numbers.append(number)
                continue
            }
            switch word {
            case "q":
                saved.append(matrix)
            case "Q":
                let last = saved.popLast()
                matrix = try #require(last)
            case "cm":
                let added = Array(numbers.suffix(6))
                try #require(added.count == 6 && matrix == [1, 0, 0, 1, 0, 0], "one matrix for each layer")
                matrix = added
            case "m", "l", "c":
                let count = word == "c" ? 6 : 2
                let values = Array(numbers.suffix(count))
                try #require(values.count == count)
                for index in stride(from: 0, to: count, by: 2) {
                    let (x, y) = (values[index], values[index + 1])
                    points.append((matrix[0] * x + matrix[2] * y + matrix[4], matrix[1] * x + matrix[3] * y + matrix[5]))
                }
            default:
                break
            }
            numbers = []
        }
        return points
    }

    private func points(of segments: [TrueTypeGlyphOutline.Segment]) -> [TrueTypeGlyphOutline.Point] {
        segments.flatMap { segment -> [TrueTypeGlyphOutline.Point] in
            switch segment {
            case let .move(point), let .line(point): [point]
            case let .curve(first, second, end): [first, second, end]
            case .close: []
            }
        }
    }

    /// The page keeps three decimals of a number, so a coordinate is off by at most half a thousandth, and its place by as much again.
    @Test("every point of every layer stands where the face puts it", arguments: [8.0, 11, 24])
    func everyPoint(size: Double) throws {
        let face = try #require(BundledFonts.colorEmoji)
        let catalog = try PDFEmbeddedFontCatalog(fonts: .dejaVu)
        for text in ["\u{1F680}", "\u{2705}", "\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}"] {
            let scalars = Array(text.unicodeScalars)
            let drawing = try #require(face.drawing(of: EmojiSegmenter.Cluster(scalars: scalars, base: scalars[0]), fontSize: size))
            let wanted = drawing.layers.flatMap { points(of: $0.segments) }

            let page = PDFPageCanvas()
            try page.drawTextRun(PDFTextRun(text: text, font: .helvetica, size: size), x: 100, y: 200, fontSet: .pdfBase, embeddedFonts: catalog)
            let drawn = try drawnPoints(page.commands)

            try #require(drawn.count == wanted.count && !wanted.isEmpty, "\(drawn.count) points drawn, \(wanted.count) in the face")
            let furthest = zip(drawn, wanted).map { drawn, wanted in
                max(abs(drawn.x - (100 + wanted.x * size / drawing.unitsPerEm)), abs(drawn.y - (200 + wanted.y * size / drawing.unitsPerEm)))
            }.max() ?? 0
            #expect(furthest <= 0.001 + 1e-9, "a point of \(text) at \(size) is \(furthest) points off")
        }
    }
}
