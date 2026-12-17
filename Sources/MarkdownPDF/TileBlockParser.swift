/// Reads the body of a ```` ```tile TYPE ```` fence into a ``TileBlock``, or says why it cannot.
enum TileBlockParser {
    /// One `key: value` line of a body, with the spaces around both taken off.
    private struct Line {
        var key: String
        var value: String
    }

    static func parse(type: String, body: String) -> TileBlock.ParseResult {
        do {
            let lines = try lines(of: body)
            switch type {
            case "pill": return try .tile(.pill(pill(lines)))
            case "progress": return try .tile(.progress(progress(lines)))
            case "kpi": return try .tile(.kpi(kpi(lines)))
            case "timeline": return try .tile(.timeline(timeline(lines)))
            case "flow": return try .tile(.flow(flow(lines)))
            case "callout": return try .tile(.callout(callout(lines)))
            case "cta": return try .tile(.cta(cta(lines)))
            case "hero": return try .tile(.hero(hero(lines)))
            case "cards": return try .tile(.cards(cards(lines)))
            default: throw Refusal("the tile type \(type) is not drawn in the PDF")
            }
        } catch let refusal as Refusal {
            return .unsupported(refusal.reason)
        } catch {
            return .unsupported("\(error)")
        }
    }

    private struct Refusal: Error {
        var reason: String

        init(_ reason: String) {
            self.reason = reason
        }
    }

    private static func lines(of body: String) throws -> [Line] {
        try body.components(separatedBy: "\n").compactMap { raw in
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                return nil
            }
            guard let colon = trimmed.firstIndex(of: ":") else {
                throw Refusal("the line '\(trimmed)' has no colon: write key: value")
            }
            return Line(
                key: String(trimmed[..<colon]).trimmingCharacters(in: .whitespaces),
                value: String(trimmed[trimmed.index(after: colon)...]).trimmingCharacters(in: .whitespaces),
            )
        }
    }

    /// The value of each allowed key, once; an unknown key and a repeated key are refusals.
    private static func values(_ lines: [Line], allowed: [String], tile: String) throws -> [String: String] {
        var values: [String: String] = [:]
        for line in lines {
            guard allowed.contains(line.key) else {
                throw Refusal("the \(tile) tile has no line \(line.key): use \(allowed.joined(separator: ", "))")
            }
            guard values[line.key] == nil else {
                throw Refusal("the \(tile) tile has the line \(line.key) twice")
            }
            values[line.key] = line.value
        }
        return values
    }

    private static func status(_ word: String?, tile: String) throws -> TileBlock.Status? {
        guard let word else {
            return nil
        }
        guard let status = TileBlock.Status(rawValue: word) else {
            throw Refusal("the \(tile)'s status is \(TileBlock.Status.words), not \(word)")
        }
        return status
    }

    private static func nonEmpty(_ text: String?) -> String? {
        text?.isEmpty == false ? text : nil
    }

    private static func pill(_ lines: [Line]) throws -> TileBlock.Pill {
        let values = try values(lines, allowed: ["status", "label"], tile: "pill")
        guard let status = try status(values["status"], tile: "pill") else {
            throw Refusal("the pill tile needs a status line: \(TileBlock.Status.words)")
        }
        return .init(status: status, label: nonEmpty(values["label"]))
    }

    private static func progress(_ lines: [Line]) throws -> TileBlock.Progress {
        let values = try values(lines, allowed: ["value", "max", "label", "status"], tile: "progress")
        guard let rawValue = values["value"] else {
            throw Refusal("the progress tile needs a value line: a whole number, 0 or more")
        }
        guard let value = Int64(rawValue), value >= 0 else {
            throw Refusal("the progress tile's value is a whole number, 0 or more, not \(rawValue)")
        }
        var max: Int64 = 100
        if let rawMax = values["max"] {
            guard let parsed = Int64(rawMax), (1 ... TileBlock.Progress.largestMax).contains(parsed) else {
                throw Refusal("the progress tile's max is a whole number from 1 to \(TileBlock.Progress.largestMax), not \(rawMax)")
            }
            max = parsed
        }
        guard value <= max else {
            throw Refusal("the progress tile's value \(value) is above its max \(max)")
        }
        return try .init(
            value: value,
            max: max,
            label: nonEmpty(values["label"]),
            status: status(values["status"], tile: "progress") ?? .running,
        )
    }

    // MARK: panels

    private static func callout(_ lines: [Line]) throws -> TileBlock.Callout {
        let values = try values(lines, allowed: ["title", "body"], tile: "callout")
        let title = nonEmpty(values["title"])
        let body = nonEmpty(values["body"])
        guard title != nil || body != nil else {
            throw Refusal("the callout tile needs a title or a body line")
        }
        return .init(title: title, body: body)
    }

    private static let buttonLines = ["primary", "secondary"]

    /// The buttons written as `[Label](url)`, the second needing the first.
    private static func buttons(_ values: [String: String], tile: String) throws -> [TileBlock.Button] {
        guard values["primary"] != nil || values["secondary"] == nil else {
            throw Refusal("the \(tile) tile has a secondary line without a primary line: write the primary button first")
        }
        return try buttonLines.compactMap { key in
            guard let value = values[key] else {
                return nil
            }
            guard value.hasPrefix("["), let close = value.range(of: "]("), value.hasSuffix(")"), close.upperBound < value.endIndex else {
                throw Refusal("the \(tile) tile's \(key) is a link written [Label](url), not \(value)")
            }
            let label = String(value[value.index(after: value.startIndex) ..< close.lowerBound])
            let destination = String(value[close.upperBound ..< value.index(before: value.endIndex)])
            return .init(label: label, destination: destination)
        }
    }

    private static func cta(_ lines: [Line]) throws -> TileBlock.CTA {
        // `width` and `headingLevel` lay out the web page; the print has no use for them.
        let values = try values(lines, allowed: ["title", "body", "primary", "secondary", "width", "headingLevel"], tile: "cta")
        guard let title = nonEmpty(values["title"]) else {
            throw Refusal("the cta tile needs a title line")
        }
        return try .init(title: title, body: nonEmpty(values["body"]), buttons: buttons(values, tile: "cta"))
    }

    /// Lines the page's hero takes that the print has no use for: the picture and the layout.
    private static let heroLines = [
        "eyebrow", "kicker", "title", "body", "lede", "primary", "secondary",
        "image", "imageDark", "imageAlt", "imageWidth", "imageHeight", "imageLink", "layout", "width", "headingLevel", "wheel",
    ]

    private static func hero(_ lines: [Line]) throws -> TileBlock.Hero {
        let values = try values(lines, allowed: heroLines, tile: "hero")
        guard let title = nonEmpty(values["title"]) else {
            throw Refusal("the hero tile needs a title line")
        }
        return try .init(
            eyebrow: nonEmpty(values["eyebrow"] ?? values["kicker"]),
            title: firstWordOfWheel(title),
            body: nonEmpty(values["body"] ?? values["lede"]),
            buttons: buttons(values, tile: "hero"),
        )
    }

    /// A title with a rolling word, `Docs for {a|b|c}`, shows its first word in print, as the page does with reduced motion. Braces without a bar are text.
    private static func firstWordOfWheel(_ title: String) -> String {
        guard let open = title.firstIndex(of: "{"), let close = title[open...].firstIndex(of: "}"), title[open ... close].contains("|") else {
            return title
        }
        let words = title[title.index(after: open) ..< close].split(separator: "|", omittingEmptySubsequences: false)
        return title[..<open] + (words.first.map(String.init) ?? "") + title[title.index(after: close)...]
    }

    private static func cards(_ lines: [Line]) throws -> TileBlock.Cards {
        var columns = 2
        var cards: [TileBlock.Card] = []
        var seen = Set<String>()
        for line in lines {
            switch line.key {
            case "columns" where cards.isEmpty:
                guard let number = Int(line.value), (1 ... 3).contains(number) else {
                    throw Refusal("the cards tile's columns is 1, 2 or 3, not \(line.value)")
                }
                columns = number
            case "width", "headingLevel":
                continue
            case "card":
                guard !line.value.isEmpty else {
                    throw Refusal("a card line has an empty title: write the title of the card")
                }
                cards.append(.init(title: line.value, badge: nil, body: nil, link: nil))
                seen = []
            // The picture and icon lines and the anchor name are for the web page; the print takes them and draws none.
            case "badge", "eyebrow", "body", "link", "image", "imageDark", "imageAlt", "imageWidth", "imageHeight",
                 "icon", "iconFile", "iconLabel", "iconSVG", "id":
                guard !cards.isEmpty else {
                    throw Refusal("the line \(line.key) comes before any card line")
                }
                guard seen.insert(line.key).inserted else {
                    throw Refusal("the card \(cards[cards.count - 1].title) has the line \(line.key) twice")
                }
                switch line.key {
                case "badge", "eyebrow": cards[cards.count - 1].badge = nonEmpty(line.value)
                case "body": cards[cards.count - 1].body = nonEmpty(line.value)
                case "link": cards[cards.count - 1].link = nonEmpty(line.value)?.linkAddress
                default: break
                }
            default:
                throw Refusal("the cards tile has no line \(line.key): use columns, card, badge, body and link")
            }
        }
        guard !cards.isEmpty else {
            throw Refusal("the cards tile has no card: start each with a card line")
        }
        return .init(columns: columns, cards: cards)
    }

    // MARK: flow

    private static func flow(_ lines: [Line]) throws -> TileBlock.Flow {
        var title: String?
        var nodes: [TileBlock.Flow.Node] = []
        var edges: [TileBlock.Flow.Edge] = []
        var declared = Set<String>()
        var current: Int?
        var seen = Set<String>()
        var direction: TileBlock.Flow.Direction?

        func position(of name: String) throws -> Int {
            let allowed = name.utf8.allSatisfy { byte in
                (0x30 ... 0x39).contains(byte) || (0x41 ... 0x5A).contains(byte) || (0x61 ... 0x7A).contains(byte)
                    || byte == 0x2D || byte == 0x5F
            }
            guard !name.isEmpty, name.utf8.count <= TileBlock.Flow.longestID, allowed else {
                throw Refusal(
                    "the flow tile's node name is letters, digits, - and _ up to \(TileBlock.Flow.longestID) characters, not \(name)",
                )
            }
            if let found = nodes.firstIndex(where: { $0.id == name }) {
                return found
            }
            nodes.append(.init(id: name, label: nil, status: nil))
            return nodes.count - 1
        }

        for line in lines {
            switch line.key {
            case "title":
                guard title == nil else { throw Refusal("the flow tile has the line title twice") }
                title = nonEmpty(line.value)
            case "direction":
                guard direction == nil else { throw Refusal("the flow tile has the line direction twice") }
                guard let chosen = TileBlock.Flow.Direction(rawValue: line.value) else {
                    throw Refusal("the flow tile's direction is right or down, not \(line.value)")
                }
                direction = chosen
            case "edge":
                let parts = line.value.components(separatedBy: "->").map { $0.trimmingCharacters(in: .whitespaces) }
                guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else {
                    throw Refusal("the flow tile's edge is written a -> b, not \(line.value)")
                }
                let edge = try TileBlock.Flow.Edge(source: position(of: parts[0]), target: position(of: parts[1]))
                guard !edges.contains(edge) else {
                    throw Refusal("the flow tile has the edge \(parts[0]) -> \(parts[1]) twice: give it once")
                }
                edges.append(edge)
            case "node":
                let index = try position(of: line.value)
                guard declared.insert(line.value).inserted else {
                    throw Refusal("the flow tile declares the node \(line.value) twice: declare it once")
                }
                current = index
                seen = []
            case "label", "status":
                guard let current else {
                    throw Refusal("the flow tile's \(line.key) comes before any node line: start the node with node: and its name")
                }
                guard seen.insert(line.key).inserted else {
                    throw Refusal("the flow node \(nodes[current].id) has the line \(line.key) twice")
                }
                if line.key == "label" {
                    guard line.value.count <= TileBlock.Flow.longestLabel else {
                        throw Refusal("the flow tile's label is \(TileBlock.Flow.longestLabel) characters at most, not \(line.value)")
                    }
                    nodes[current].label = nonEmpty(line.value)
                } else {
                    nodes[current].status = try status(line.value, tile: "flow tile")
                }
            default:
                throw Refusal("the flow tile has no line \(line.key): use title, edge, node, label and status")
            }
        }
        guard !nodes.isEmpty else {
            throw Refusal("the flow has no node: add an edge line, written a -> b")
        }
        guard nodes.count <= TileBlock.Flow.mostNodes else {
            throw Refusal("the flow tile has \(nodes.count) nodes: use \(TileBlock.Flow.mostNodes) at most")
        }
        guard edges.count <= TileBlock.Flow.mostEdges else {
            throw Refusal("the flow tile has \(edges.count) edges: use \(TileBlock.Flow.mostEdges) at most")
        }
        if let path = TileBlock.Flow.cycle(nodeCount: nodes.count, edges: edges) {
            let names = path.map { nodes[$0].id }.joined(separator: " -> ")
            let way = direction == .down ? "top to bottom" : "left to right"
            throw Refusal("the flow tile has a cycle: \(names). A flow is drawn \(way), so remove one of these edges")
        }
        let layout = TileBlock.Flow.Layout(nodeCount: nodes.count, edges: edges, direction: direction ?? .right)
        return .init(title: title, nodes: nodes, edges: edges, layout: layout)
    }

    private static let eventLines = ["date", "time", "body"]

    private static func timeline(_ lines: [Line]) throws -> TileBlock.Timeline {
        var descending = false
        var events: [(event: TileBlock.Timeline.Event, lines: [String: String])] = []
        for line in lines {
            switch line.key {
            case "order":
                guard events.isEmpty else {
                    throw Refusal("the order line comes after an event: write it before the first event")
                }
                switch line.value {
                case "ascending": descending = false
                case "descending": descending = true
                default: throw Refusal("the timeline's order is ascending or descending, not \(line.value)")
                }
            case "event":
                guard !line.value.isEmpty else {
                    throw Refusal("an event line has an empty title: write the name of the event")
                }
                events.append((.init(title: line.value, date: "", time: nil, body: nil), [:]))
            case _ where eventLines.contains(line.key):
                guard !events.isEmpty else {
                    throw Refusal("the line \(line.key) comes before any event line")
                }
                guard events[events.count - 1].lines[line.key] == nil else {
                    throw Refusal("the event \(events[events.count - 1].event.title) has the line \(line.key) twice")
                }
                events[events.count - 1].lines[line.key] = line.value
            default:
                throw Refusal("the timeline tile has no line \(line.key): use order, event, \(eventLines.joined(separator: ", "))")
            }
        }
        guard !events.isEmpty else {
            throw Refusal("the timeline has no event: start each with an event line")
        }
        guard events.count <= TileBlock.Timeline.mostEvents else {
            throw Refusal("the timeline has \(events.count) events: use \(TileBlock.Timeline.mostEvents) at most")
        }
        let checked = try events.map { try checkedEvent($0.event, lines: $0.lines) }
        let ordered = checked.enumerated().sorted { left, right in
            let (l, r) = (key(left.element), key(right.element))
            if l != r {
                return descending ? l > r : l < r
            }
            return left.offset < right.offset
        }
        return .init(descending: descending, events: ordered.map(\.element))
    }

    /// The date and time as one sortable text; an event without a time is at 00:00.
    private static func key(_ event: TileBlock.Timeline.Event) -> String {
        event.date + " " + (event.time ?? "00:00")
    }

    private static func checkedEvent(
        _ event: TileBlock.Timeline.Event,
        lines: [String: String],
    ) throws -> TileBlock.Timeline.Event {
        var event = event
        guard let date = lines["date"] else {
            throw Refusal("the event \(event.title) needs a date line, written YYYY-MM-DD")
        }
        guard TileBlock.Timeline.isDate(date) else {
            throw Refusal("the date \(date) is not a real calendar date: write YYYY-MM-DD")
        }
        event.date = date
        if let time = lines["time"] {
            guard TileBlock.Timeline.isTime(time) else {
                throw Refusal("the time \(time) is not a time from 00:00 to 23:59: write HH:MM")
            }
            event.time = time
        }
        event.body = nonEmpty(lines["body"])
        return event
    }

    private static let cardLines = ["value", "delta", "trend", "tone", "note"]

    private static func kpi(_ lines: [Line]) throws -> [TileBlock.KPICard] {
        var groups: [(label: String, lines: [Line])] = []
        for line in lines {
            if line.key == "kpi" {
                guard !line.value.isEmpty else {
                    throw Refusal("a kpi line has an empty label: write the name of the figure")
                }
                groups.append((line.value, []))
            } else if !cardLines.contains(line.key) {
                throw Refusal("the kpi tile has no line \(line.key): use kpi, \(cardLines.joined(separator: ", "))")
            } else if groups.isEmpty {
                throw Refusal("the line \(line.key) comes before any kpi line")
            } else {
                groups[groups.count - 1].lines.append(line)
            }
        }
        guard !groups.isEmpty else {
            throw Refusal("the kpi row has no card: start each with a kpi line")
        }
        guard groups.count <= TileBlock.mostCards else {
            throw Refusal("the kpi row has \(groups.count) cards: use \(TileBlock.mostCards) at most")
        }
        return try groups.map(card)
    }

    private static func card(_ group: (label: String, lines: [Line])) throws -> TileBlock.KPICard {
        var values: [String: String] = [:]
        for line in group.lines {
            guard values[line.key] == nil else {
                throw Refusal("the card \(group.label) has the line \(line.key) twice")
            }
            values[line.key] = line.value
        }
        guard let value = values["value"], !value.isEmpty else {
            throw Refusal("the card \(group.label) needs a value line")
        }
        return try .init(label: group.label, value: value, change: change(values, card: group.label), note: nonEmpty(values["note"]))
    }

    private static func change(_ values: [String: String], card: String) throws -> TileBlock.KPICard.Change? {
        guard let delta = values["delta"] else {
            if values["trend"] != nil || values["tone"] != nil {
                throw Refusal("the card \(card) has a trend or a tone but no delta")
            }
            return nil
        }
        var trend = TileBlock.Trend(sign: delta)
        if let word = values["trend"] {
            guard let explicit = TileBlock.Trend(rawValue: word) else {
                throw Refusal("the card \(card)'s trend is up, down or flat, not \(word)")
            }
            trend = explicit
        }
        var tone = trend.defaultTone
        if let word = values["tone"] {
            guard let explicit = TileBlock.Tone(rawValue: word) else {
                throw Refusal("the card \(card)'s tone is good, bad or neutral, not \(word)")
            }
            tone = explicit
        }
        return .init(trend: trend, tone: tone, delta: delta)
    }
}
