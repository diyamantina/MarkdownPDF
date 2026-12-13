import Foundation
@testable import MarkdownPDF
import Testing

/// A flow tile in the PDF: a dependency graph drawn as rounded boxes in columns joined by curved arrows, laid out by the SAME closed form as the page's SVG
/// (`TileDown` `FlowLayout`): a node's layer is the length of the longest path into it, its row is its place among the nodes of its layer in the order
/// they first appear, x = 12 + layer * 200, y = 12 + row * 64, boxes 140 by 40.
///
/// `fixture` is the shared answer key, ONE file (`Fixtures/flow-layout.txt`) read by this suite and by TileDown's `FlowSharedFixtureTests`, so a page's picture
/// and its print can never put a box in a different place.
@Suite("Tile blocks: the flow graph")
struct TileFlowTests {
    struct Case: Sendable {
        var name: String
        var lines: String
        var nodes: [(id: String, layer: Int, row: Int, x: Int, y: Int)]
        var width: Int
        var height: Int
    }

    /// The cases of `Fixtures/flow-layout.txt`, the one answer key that TileDown's tests read too (its `FlowSharedFixtureTests` finds this file in the
    /// MarkdownPDF checkout it builds against). A fixture that cannot be read or parsed fails every test that needs it: nothing is skipped.
    static let fixture: [Case] = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/flow-layout.txt")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return [Case(name: "the fixture file cannot be read", lines: "", nodes: [], width: -1, height: -1)]
        }
        return parseFixture(text)
    }()

    /// The cases of the fixture text: `case:` NAME, `lines:` then the lines of the tile, `nodes:` then `id layer row x y`, `size: W H`, `----`.
    static func parseFixture(_ text: String) -> [Case] {
        var cases: [Case] = []
        var current: Case?
        var section = ""
        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") {
                continue
            }
            if line == "----" {
                if let finished = current {
                    cases.append(finished)
                }
                current = nil
                continue
            }
            if line.hasPrefix("case:") {
                current = Case(name: String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces), lines: "", nodes: [], width: 0, height: 0)
                section = ""
            } else if line == "lines:" || line == "nodes:" {
                section = line
            } else if line.hasPrefix("size:") {
                let numbers = line.dropFirst(5).split(separator: " ").compactMap { Int($0) }
                if numbers.count == 2 {
                    current?.width = numbers[0]
                    current?.height = numbers[1]
                }
            } else if section == "lines:" {
                if let existing = current?.lines {
                    current?.lines = existing.isEmpty ? line : existing + "\n" + line
                }
            } else if section == "nodes:" {
                let parts = line.split(separator: " ").map(String.init)
                if parts.count == 5, let layer = Int(parts[1]), let row = Int(parts[2]), let x = Int(parts[3]), let y = Int(parts[4]) {
                    current?.nodes.append((parts[0], layer, row, x, y))
                }
            }
        }
        return cases
    }

    @Test("the fixture file holds the nine cases, each with nodes and a size")
    func fixtureIsRead() {
        #expect(Self.fixture.count == 9, Comment(rawValue: "\(Self.fixture.map(\.name))"))
        #expect(Self.fixture.allSatisfy { !$0.nodes.isEmpty && $0.width > 0 && $0.height > 0 && !$0.lines.isEmpty })
    }

    private func flow(_ body: String) -> TileBlock.Flow? {
        if case let .tile(.flow(flow)) = TileBlock.parse(type: "flow", body: body) {
            return flow
        }
        return nil
    }

    private func refusal(_ body: String) -> String? {
        if case let .unsupported(reason) = TileBlock.parse(type: "flow", body: body) {
            return reason
        }
        return nil
    }

    @Test("the layout is the shared answer key, box for box", arguments: fixture)
    func sharedFixture(_ item: Case) throws {
        let flow = try #require(flow(item.lines), Comment(rawValue: item.name))
        #expect(flow.nodes.map(\.id) == item.nodes.map(\.id), Comment(rawValue: item.name))
        let layout = flow.layout
        #expect(layout.layers == item.nodes.map(\.layer), Comment(rawValue: item.name))
        #expect(layout.rows == item.nodes.map(\.row), Comment(rawValue: item.name))
        #expect(item.nodes.indices.map { layout.left(ofNode: $0) } == item.nodes.map(\.x), Comment(rawValue: item.name))
        #expect(item.nodes.indices.map { layout.top(ofNode: $0) } == item.nodes.map(\.y), Comment(rawValue: item.name))
        #expect(layout.width == item.width && layout.height == item.height, Comment(rawValue: item.name))
    }

    @Test("a node shows its label or its name, and a title is kept only when written")
    func parts() throws {
        let flow = try #require(flow("title: Build pipeline\nedge: a -> b\nnode: a\nlabel: Parse\nstatus: done"))
        #expect(flow.title == "Build pipeline")
        #expect(flow.nodes[0] == .init(id: "a", label: "Parse", status: .done))
        #expect(flow.nodes[0].shown == "Parse" && flow.nodes[1].shown == "b")
        #expect(self.flow("edge: a -> b")?.title == nil)
        #expect(flow.edges == [.init(source: 0, target: 1)])
    }

    @Test("every mistake is a refusal that says what to change", arguments: [
        ("", "no node"),
        ("edge: a", "a -> b"),
        ("edge: a -> b -> c", "a -> b"),
        ("edge: a -> ", "a -> b"),
        ("edge: a b -> c", "node name"),
        ("edge: a -> a", "cycle"),
        ("edge: a -> b\nedge: b -> a", "cycle"),
        ("edge: a -> b\nedge: a -> b", "twice"),
        ("node: a\nnode: a", "twice"),
        ("label: x", "before any node"),
        ("node: a\nlabel: x\nlabel: y", "twice"),
        ("node: a\nlabel: 0123456789012345678", "18"),
        ("node: a\nstatus: ok", "running, waiting, blocked, done or failed"),
        ("edge: a -> b\ncolor: red", "color"),
        ("title: A\ntitle: B\nedge: a -> b", "title"),
    ])
    func refusals(body: String, mention: String) {
        let reason = refusal(body)
        #expect(reason?.contains(mention) == true, Comment(rawValue: reason ?? "no refusal"))
    }

    @Test("a node name is letters, digits, dash and underscore, up to 32 characters")
    func names() {
        #expect(flow("edge: a-1 -> b_2") != nil)
        #expect(flow("edge: \(String(repeating: "x", count: 32)) -> y") != nil)
        #expect(refusal("edge: \(String(repeating: "x", count: 33)) -> y")?.contains("node name") == true)
    }

    @Test("sixty nodes and two hundred edges are fine; sixty-one nodes are not")
    func limits() {
        let chain = (1 ..< 60).map { "edge: n\($0) -> n\($0 + 1)" }.joined(separator: "\n")
        #expect(flow(chain) != nil)
        #expect(refusal(chain + "\nedge: n60 -> n61")?.contains("60") == true)
    }

    // MARK: the PDF

    private func pdfWords(_ body: String) throws -> [MarkdownPDF.Inspect.Reader.Word] {
        let markdown = "```tile flow\n\(body)\n```\n"
        return try MarkdownPDF.Inspect.Reader(data: MarkdownPDF.Render.Engine().render(markdown: markdown)).pages.flatMap(\.words)
    }

    @Test("the PDF prints the title and each node's text, in the order of the nodes, inside the page")
    func printed() throws {
        let words = try pdfWords("title: Build pipeline\nedge: parse -> build\nedge: build -> test\nnode: test\nlabel: Run tests\nstatus: running")
        #expect(words.map(\.text) == ["Build", "pipeline", "parse", "build", "Run", "tests"], Comment(rawValue: "\(words.map(\.text))"))
        #expect(words.allSatisfy { $0.width > 0 && $0.x >= 0 && $0.x + $0.width <= 595.28 })
    }

    @Test("the boxes are where the layout puts them, scaled by one factor to fit the page and no further")
    func boxesInThePDF() throws {
        let data = try MarkdownPDF.Render.Engine().render(markdown: "```tile flow\nedge: a -> b\nedge: b -> c\n```\n")
        let tokens = (String(data: data, encoding: .isoLatin1) ?? "").split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
        // the picture is 564 wide: it fits a 487.28 point measure only when scaled
        let scale = 487.28 / 564
        let lefts = tokens.enumerated().compactMap { index, token -> Double? in
            guard token == "m", index >= 2, let x = Double(tokens[index - 2]) else { return nil }
            return x
        }
        // each rounded box starts its path at x + radius: a, b and c at layers 0, 1 and 2
        for layer in 0 ..< 3 {
            let expected = 54 + Double(12 + layer * 200) * scale + 8 * scale
            #expect(lefts.contains { abs($0 - expected) < 0.01 }, Comment(rawValue: "layer \(layer): \(expected) in \(lefts)"))
        }
    }

    @Test("a small graph is drawn at its own size, not stretched")
    func notStretched() throws {
        let data = try MarkdownPDF.Render.Engine().render(markdown: "```tile flow\nedge: a -> b\n```\n")
        let tokens = (String(data: data, encoding: .isoLatin1) ?? "").split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
        let lefts = tokens.enumerated().compactMap { index, token -> Double? in
            guard token == "m", index >= 2, let x = Double(tokens[index - 2]) else { return nil }
            return x
        }
        // 364 wide fits 487.28: scale 1, so box b starts at 54 + 212 + 8
        #expect(lefts.contains { abs($0 - (54 + 212 + 8)) < 0.01 }, Comment(rawValue: "\(lefts)"))
    }

    @Test("a direction line is right or down, written once")
    func directionLine() {
        #expect(flow("edge: a -> b")?.direction == .right)
        #expect(flow("direction: right\nedge: a -> b") == flow("edge: a -> b"))
        #expect(flow("edge: a -> b\ndirection: down")?.direction == .down)
        #expect(refusal("direction: up\nedge: a -> b")?.contains("right or down") == true)
        #expect(refusal("direction:\nedge: a -> b")?.contains("right or down") == true)
        #expect(refusal("direction: down\ndirection: down\nedge: a -> b")?.contains("twice") == true)
        #expect(refusal("direction: down\nedge: a -> b\nedge: b -> a")?.contains("top to bottom") == true)
    }

    private func tokens(_ body: String) throws -> [String] {
        let data = try MarkdownPDF.Render.Engine().render(markdown: "```tile flow\n\(body)\n```\n")
        return (String(data: data, encoding: .isoLatin1) ?? "").split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
    }

    /// Where each path of the page starts, as the operands of every `m` operator.
    private func pathStarts(_ body: String) throws -> [(x: Double, y: Double)] {
        let tokens = try tokens(body)
        return tokens.indices.compactMap { index in
            guard tokens[index] == "m", index >= 2, let x = Double(tokens[index - 2]), let y = Double(tokens[index - 1]) else { return nil }
            return (x, y)
        }
    }

    @Test("a flow running down is drawn top to bottom, each box where the layout puts it")
    func downInThePDF() throws {
        let starts = try pathStarts("direction: down\nedge: a -> b\nedge: b -> c")
        // 224 by 232 units fits the page, so one unit is one point; the picture is centred in the 487.28 point measure, as the page centres it, and each
        // box path starts at x + radius.
        let boxes = starts.filter { abs($0.x - (54 + (487.28 - 224) / 2 + 12 + 8)) < 0.01 }
        #expect(boxes.count == 3, Comment(rawValue: "\(starts)"))
        let heights = boxes.map(\.y)
        #expect(zip(heights, heights.dropFirst()).allSatisfy { abs($0 - $1 - 80) < 0.01 }, Comment(rawValue: "\(heights)"))
    }

    @Test("a chain too long for one page running down is scaled until it fits, whole, on a page")
    func longChainDown() throws {
        let chain = (1 ..< 30).map { "edge: n\($0) -> n\($0 + 1)" }.joined(separator: "\n")
        let data = try MarkdownPDF.Render.Engine().render(markdown: "```tile flow\ntitle: Long\ndirection: down\n\(chain)\n```\n")
        let reader = try MarkdownPDF.Inspect.Reader(data: data)
        let words = reader.pages.flatMap(\.words)
        #expect(reader.pages.count == 1)
        #expect(words.count == 31, Comment(rawValue: "\(words.map(\.text))"))
        let starts = try pathStarts("title: Long\ndirection: down\n\(chain)")
        #expect(starts.allSatisfy { $0.y >= 54 - 0.01 }, Comment(rawValue: "\(starts.map(\.y).min() ?? 0)"))
    }

    @Test("a column too tall for one page running right is scaled until it fits, whole, on a page")
    func tallColumnRight() throws {
        let body = "title: Tall\n" + (1 ... 30).map { "edge: root -> leaf\($0)" }.joined(separator: "\n")
        let data = try MarkdownPDF.Render.Engine().render(markdown: "```tile flow\n\(body)\n```\n")
        let reader = try MarkdownPDF.Inspect.Reader(data: data)
        let words = reader.pages.flatMap(\.words)
        #expect(reader.pages.count == 1)
        #expect(words.count == 32, Comment(rawValue: "\(words.map(\.text))"))
        let starts = try pathStarts(body)
        #expect(starts.allSatisfy { $0.y >= 54 - 0.01 }, Comment(rawValue: "\(starts.map(\.y).min() ?? 0)"))
    }

    @Test("a refused flow prints as a code block that says why")
    func refused() throws {
        let words = try pdfWords("edge: a -> b\nedge: b -> a").map(\.text)
        #expect(words.contains("Unsupported") && words.contains("cycle:"), Comment(rawValue: "\(words)"))
    }
}
