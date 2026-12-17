/// The tiles that are text in a box: a callout, a call to action, a hero and a grid of cards. The text of each is inline Markdown (emphasis, code, links), and
/// a button is a link written `[Label](url)`.
extension TileBlock {
    struct Callout: Equatable {
        /// Nil when the writer gave none: the page has the word of its language then.
        var title: String?
        var body: String?
    }

    /// A button of a call to action or a hero: a label that is a link.
    struct Button: Equatable {
        var label: String
        var destination: String
    }

    struct CTA: Equatable {
        var title: String
        var body: String?
        var buttons: [Button]
    }

    struct Hero: Equatable {
        var eyebrow: String?
        var title: String?
        var body: String?
        var buttons: [Button]
    }

    struct Card: Equatable {
        var title: String
        var badge: String?
        var body: String?
        var link: String?
    }

    struct Cards: Equatable {
        var columns: Int
        var cards: [Card]
    }

    /// The type named by the info string of a fence ```` ```tile TYPE ````, or nil when the fence is no tile.
    static func fenceType(_ info: String?) -> String? {
        let words = info?.split(whereSeparator: \.isWhitespace).map(String.init) ?? []
        guard words.count == 2, words[0].lowercased() == "tile" else {
            return nil
        }
        return words[1].lowercased()
    }

    /// The texts of the tile that are read as inline Markdown, in the order they are drawn. Empty for a tile that is not
    /// text in a box.
    var inlineMarkdownTexts: [String] {
        switch self {
        case let .callout(callout):
            [callout.title, callout.body].compactMap(\.self)
        case let .cta(cta):
            [cta.title, cta.body].compactMap(\.self)
        case let .hero(hero):
            [hero.eyebrow, hero.title, hero.body].compactMap(\.self)
        case let .cards(grid):
            grid.cards.flatMap { [$0.badge, $0.title, $0.body].compactMap(\.self) }
        case .pill, .progress, .kpi, .timeline, .flow:
            []
        }
    }
}
