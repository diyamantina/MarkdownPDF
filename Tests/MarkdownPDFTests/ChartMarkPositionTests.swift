import Foundation
@testable import MarkdownPDF
import Testing

/// Bars and points are where the data says. The answer key is the page itself as a reader sees it, its gridlines and the numbers beside
/// them, and the closed form from a value to its place between two of them. A mark that agrees with the code and not with the axis fails.
@Suite("Chart marks stand where their values are")
struct ChartMarkPositionTests {
    /// A coordinate is printed with two decimals, so each is off by at most 0.005. A place read between two gridlines and compared with a
    /// mark adds two such errors, and a height subtracts two places.
    private static let tolerance = 0.021

    /// The y values of the two series of each chart: whole, signed, fractional, small, large, equal and zero.
    static let datasets: [[[Double]]] = [
        [[1, 2, 3], [3, 2, 1]],
        [[220, 96, 84], [60, 0, 12]],
        [[-5, 10, -20], [4, -4, 0]],
        [[0.5, 1.5, 2.5], [0.25, 0.75, 1.25]],
        [[10.05, 10.1, 10.2], [10.15, 10.05, 10.1]],
        [[0.001, 0.002, 0.005], [0.004, 0.003, 0.001]],
        [[1_000_000, 2_500_000, 500_000], [750_000, 1, 3_000_000]],
        [[7, 7, 7], [7, 7, 7]],
    ] + seeded(count: 24)

    /// A linear congruential generator, so that the seeded charts are the same in every run.
    private static func seeded(count: Int) -> [[[Double]]] {
        var state: UInt64 = 20_261_213
        func next() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 40) / Double(1 << 24)
        }
        return (0 ..< count).map { index in
            let scale = [0.01, 1, 10, 1000][index % 4]
            let shift = index % 3 == 0 ? -0.5 : 0
            return (0 ..< 2).map { _ in (0 ..< 3).map { _ in ((next() + shift) * scale * 1000).rounded() / 1000 } }
        }
    }

    private static func list(_ values: [Double]) -> String {
        values.map { "\($0)" }.joined(separator: ", ")
    }

    private static func fence(_ lines: [String]) -> String {
        (["```chart"] + lines + ["```"]).joined(separator: "\n")
    }

    /// The place of a value on the y axis, from the lowest and highest gridline and the number written beside each; every other gridline
    /// has to lie on the same line, or the axis labels are not true.
    private func yScale(_ page: ChartMarkPage) throws -> (Double) -> Double {
        let lines = page.strokes.filter { $0.width == 0.25 && $0.points.count == 2 }.map(\.points)
        let ticks = try lines.map { line -> (value: Double, y: Double) in
            let y = line[0].y
            // The label ends 6 points left of the plot, its baseline 0.35 of its size under the gridline.
            let run = try #require(
                page.runs.first { abs($0.x + $0.width - (line[0].x - 6)) < 0.05 && abs($0.y - (y - $0.fontSize * 0.35)) < 0.05 },
                "a gridline at \(y) has no number",
            )
            return try (#require(Double(run.text), "`\(run.text)` is not a number"), y)
        }.sorted { $0.y < $1.y }
        let first = try #require(ticks.first)
        let last = try #require(ticks.last)
        try #require(ticks.count >= 2 && last.value > first.value, "the axis numbers \(ticks.map(\.value)) do not rise")
        let scale = { (value: Double) in first.y + (value - first.value) / (last.value - first.value) * (last.y - first.y) }
        for tick in ticks {
            #expect(abs(scale(tick.value) - tick.y) <= Self.tolerance, "the number \(tick.value) is not at its place: \(ticks.map(\.value))")
        }
        return scale
    }

    /// The left end, right end and top of the plot, from the two axis lines.
    private func plot(_ page: ChartMarkPage) throws -> (left: Double, right: Double, top: Double) {
        let axes = page.strokes.filter { $0.width == 0.65 && $0.points.count == 2 }.map(\.points)
        let vertical = try #require(axes.first { $0[0].x == $0[1].x }, "no y axis")
        let horizontal = try #require(axes.first { $0[0].y == $0[1].y }, "no x axis")
        return (horizontal[0].x, horizontal[1].x, max(vertical[0].y, vertical[1].y))
    }

    @Test("a bar runs from zero to its value, in its own third of its category's band", arguments: datasets)
    func bars(values: [[Double]]) throws {
        let page = try ChartMarkPage(markdown: Self.fence([
            "type: bar", "categories: A, B, C", "series: one = \(Self.list(values[0]))", "series: two = \(Self.list(values[1]))",
        ]))
        let y = try yScale(page)
        let plot = try plot(page)
        let band = (plot.right - plot.left) / 3
        // The bars of a category share 0.68 of its band, side by side, with a point between them.
        let width = band * 0.68 / 2
        for (series, data) in values.enumerated() {
            // The swatches of the legend are rectangles of 10 by 8 points.
            let bars = page.marks.filter { $0.series == series }.compactMap(\.rectangle).filter { $0.width != 10 || $0.height != 8 }
            try #require(bars.count == 3, "series \(series) drew \(bars.count) bars")
            for (index, value) in data.enumerated() {
                let bar = bars[index]
                let left = plot.left + Double(index) * band + band * 0.16 + Double(series) * width
                #expect(abs(bar.x - left) <= Self.tolerance, "bar \(index) of series \(series) starts at \(bar.x), not \(left)")
                #expect(abs(bar.width - (width - 1)) <= Self.tolerance)
                #expect(abs(bar.y - min(y(0), y(value))) <= Self.tolerance, "bar of \(value) has its foot at \(bar.y)")
                // A bar of no height is still drawn, 0.8 points high.
                let height = max(0.8, abs(y(value) - y(0)))
                #expect(abs(bar.height - height) <= Self.tolerance, "bar of \(value) is \(bar.height) high, not \(height)")
            }
        }
    }

    @Test("a line's points stand at their x and y values", arguments: datasets)
    func linesOnNumbers(values: [[Double]]) throws {
        let x: [Double] = [1, 4, 16]
        let page = try ChartMarkPage(markdown: Self.fence([
            "type: line", "x: \(Self.list(x))", "series: one = \(Self.list(values[0]))", "series: two = \(Self.list(values[1]))",
        ]))
        let y = try yScale(page)
        let plot = try plot(page)
        // The x axis of a line runs from the least x to the greatest.
        try check(page, values: values, y: y) { index in plot.left + (x[index] - 1) / 15 * (plot.right - plot.left) }
    }

    @Test("a line's points stand over the names of their categories", arguments: datasets)
    func linesOnCategories(values: [[Double]]) throws {
        let categories = ["Ab", "Cd", "Ef"]
        let page = try ChartMarkPage(markdown: Self.fence([
            "type: line", "categories: \(categories.joined(separator: ", "))",
            "series: one = \(Self.list(values[0]))", "series: two = \(Self.list(values[1]))",
        ]))
        let y = try yScale(page)
        let centres = try categories.map { name in
            let run = try #require(page.runs.first { $0.text == name }, "no name \(name)")
            return run.x + run.width / 2
        }
        try check(page, values: values, y: y) { centres[$0] }
    }

    private func check(_ page: ChartMarkPage, values: [[Double]], y: (Double) -> Double, x: (Int) -> Double) throws {
        for (series, data) in values.enumerated() {
            let circles = page.marks.filter { $0.series == series && $0.curves == 4 }
            try #require(circles.count == 3, "series \(series) drew \(circles.count) points")
            let line = try #require(
                page.strokes.first { $0.width == 1.2 && $0.points.count == 3 && abs($0.points[0].y - y(data[0])) <= Self.tolerance },
                "no line through series \(series)",
            )
            for (index, value) in data.enumerated() {
                // The four curves of a circle end right, top, left and bottom of its centre.
                let ends = circles[index].points.suffix(4)
                let centre = ChartMarkPage.Point(x: ends.map(\.x).reduce(0, +) / 4, y: ends.map(\.y).reduce(0, +) / 4)
                for point in [centre, line.points[index]] {
                    #expect(abs(point.x - x(index)) <= Self.tolerance, "point \(index) is at x \(point.x), not \(x(index))")
                    #expect(abs(point.y - y(value)) <= Self.tolerance, "point of \(value) is at y \(point.y), not \(y(value))")
                }
            }
        }
    }

    @Test("a pie's slices turn clockwise from twelve o'clock, each by its share", arguments: datasets)
    func pie(values: [[Double]]) throws {
        // Three slices, one for each colour the reader knows, none of them empty.
        let shares = values[0].map { abs($0) + 1 }
        let lines = zip(["a", "b", "c"], shares).map { "slice: \($0) = \($1)" }
        let page = try ChartMarkPage(markdown: Self.fence(["type: pie"] + lines))
        let slices = (0 ..< 3).compactMap { index in page.marks.first { $0.series == index && $0.rectangle == nil } }
        try #require(slices.count == 3)
        // The centre is the point every slice has; the first slice starts straight above it.
        let centre = try #require(slices[0].points.first { point in slices.allSatisfy { $0.points.contains(point) } })
        let top = try #require(slices[0].points.first { abs($0.x - centre.x) <= Self.tolerance && $0.y > centre.y })
        let radius = top.y - centre.y
        var before = 0.0
        for (index, slice) in slices.enumerated() {
            for turn in [before, before + shares[index] / shares.reduce(0, +)] {
                let angle = Double.pi / 2 - 2 * Double.pi * turn
                let wanted = (x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
                #expect(
                    slice.points.contains { abs($0.x - wanted.x) <= 0.03 && abs($0.y - wanted.y) <= 0.03 },
                    "slice \(index) of \(shares) has no edge at turn \(turn)",
                )
            }
            before += shares[index] / shares.reduce(0, +)
        }
    }

    @Test("a scatter chart's points stand at their x and y values", arguments: datasets)
    func scatter(values: [[Double]]) throws {
        let pairs = zip(values[0], values[1]).map { "(\($0), \($1))" }.joined(separator: ", ")
        let page = try ChartMarkPage(markdown: Self.fence(["type: scatter", "points: one = \(pairs)"]))
        let y = try yScale(page)
        let lines = page.strokes.filter { $0.width == 0.2 && $0.points.count == 2 }.map(\.points)
        // The numbers under the x gridlines; one that was moved off its line to stay on the page is not used.
        let ticks = lines.compactMap { line -> (value: Double, x: Double)? in
            page.runs.first { abs($0.x + $0.width / 2 - line[0].x) < 0.05 && $0.y < line[0].y && Double($0.text) != nil }
                .flatMap { run in Double(run.text).map { ($0, line[0].x) } }
        }
        let first = try #require(ticks.first)
        let last = try #require(ticks.last)
        try #require(last.value > first.value, "the x numbers \(ticks.map(\.value)) do not rise")
        let x = { (value: Double) in first.x + (value - first.value) / (last.value - first.value) * (last.x - first.x) }
        for tick in ticks {
            #expect(abs(x(tick.value) - tick.x) <= Self.tolerance, "the number \(tick.value) is not at its place")
        }
        let circles = page.marks.filter { $0.series == 0 && $0.curves == 4 }
        try #require(circles.count == 3)
        for (index, circle) in circles.enumerated() {
            let ends = circle.points.suffix(4)
            #expect(abs(ends.map(\.x).reduce(0, +) / 4 - x(values[0][index])) <= Self.tolerance, "point \(index) of \(pairs)")
            #expect(abs(ends.map(\.y).reduce(0, +) / 4 - y(values[1][index])) <= Self.tolerance, "point \(index) of \(pairs)")
        }
    }
}

extension ChartMarkPositionTests {
    static let legendCharts = [
        "type: bar\ncategories: A, B\nseries: one = 3, 1\nseries: two = 1, 2",
        "type: bar\ncategories: A, B\nseries: one = 3, 1",
        "type: line\nseries: one = 1, 3\nseries: two = 2, 2",
        "type: scatter\npoints: one = (1, 3), (2, 1)",
    ]

    @Test("the legend stands above the plot and its y label, with a title and without one", arguments: legendCharts)
    func legendIsAboveThePlot(chart: String) throws {
        var gaps: [Double] = []
        for title in ["", "title: Share\n"] {
            let page = try ChartMarkPage(markdown: Self.fence((title + "y-label: Count\n" + chart).components(separatedBy: "\n")))
            let plotTop = try plot(page).top
            let swatches = page.marks.compactMap(\.rectangle).filter { $0.width == 10 && $0.height == 8 }
            let lowest = try #require(swatches.map(\.y).min(), "no legend")
            let label = try #require(page.runs.first { $0.text == "Count" })
            #expect(lowest > plotTop, "the legend of \(title + chart) starts at \(lowest), inside the plot that ends at \(plotTop)")
            #expect(lowest > label.y + label.fontSize, "the legend runs into the y label")
            gaps.append(lowest - plotTop)
        }
        #expect(abs(gaps[0] - gaps[1]) <= Self.tolerance, "the legend stands \(gaps) points above the plot without and with a title")
    }
}
