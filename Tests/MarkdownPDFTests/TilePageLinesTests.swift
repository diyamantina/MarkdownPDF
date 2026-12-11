@testable import MarkdownPDF
import Testing

@Suite("A tile takes every line the web page takes")
struct TilePageLinesTests {
    /// The tile, the lines that make it drawable, and the further lines TileDown accepts on it.
    private static let cases: [(type: String, base: String, extra: [String])] = [
        ("cta", "title: T", ["width", "headingLevel"]),
        ("hero", "title: T", ["image", "imageDark", "imageAlt", "imageWidth", "imageHeight", "imageLink", "layout", "width", "headingLevel", "wheel"]),
        (
            "cards", "card: C",
            ["body", "link", "badge", "eyebrow", "image", "imageDark", "imageAlt", "imageWidth", "imageHeight", "icon", "iconFile", "iconLabel", "iconSVG", "id"],
        ),
    ]

    @Test("the tile is drawn with each of them", arguments: cases.indices)
    func drawn(index: Int) {
        let (type, base, extra) = Self.cases[index]

        for key in extra {
            let result = TileBlock.parse(type: type, body: "\(base)\n\(key): 2")

            guard case .tile = result else {
                Issue.record("\(type) refused \(key): \(result)")
                continue
            }
        }
    }

    @Test("a line neither takes is still refused", arguments: cases.indices)
    func refused(index: Int) {
        let (type, base, _) = Self.cases[index]

        guard case .unsupported = TileBlock.parse(type: type, body: "\(base)\ncolour: red") else {
            Issue.record("\(type) accepted an unknown line")
            return
        }
    }
}
