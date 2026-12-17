import Foundation

/// The blocks of the default colophon page. See ``MarkdownPDF/Render/Options/Colophon`` for the
/// Markdown they stand for.
///
/// The blocks are built directly, not parsed from a Markdown string, so a title or
/// an author that contains `*`, `_`, brackets or backslashes is drawn literally
/// instead of being read as Markup.
enum ColophonDefaultText {
    static let sourceURL = "https://codeberg.org/MarkdownPdfHQ/MarkdownPDF"

    static func blocks(
        title: String?,
        author: String?,
        words: MarkdownPDF.Render.Options.Words = .english,
    ) -> [MarkdownPDF.Input.Block] {
        var blocks: [MarkdownPDF.Input.Block] = [.heading(level: 1, content: [.text(words.colophon)])]
        let title = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let author = author?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let firstLine: String? = switch (title.isEmpty, author.isEmpty) {
        case (false, false): words.colophonTitleByAuthor
        case (false, true): words.colophonTitle
        case (true, false): words.colophonByAuthor
        case (true, true): nil
        }
        if let firstLine {
            blocks.append(.paragraph(content(of: firstLine, ["title": .emphasis([.text(title)]), "author": .text(author)])))
        }
        blocks.append(.paragraph([.text(words.colophonText)]))
        let link = MarkdownPDF.Input.Inline.link(children: [.text(sourceURL)], destination: sourceURL, title: nil)
        blocks.append(.paragraph(content(of: words.colophonSource, ["address": link])))
        return blocks
    }

    /// The pattern with `values` in its places. Texts that stand side by side become one, as the parser makes them.
    private static func content(of pattern: String, _ values: [String: MarkdownPDF.Input.Inline]) -> [MarkdownPDF.Input.Inline] {
        var result: [MarkdownPDF.Input.Inline] = []
        for piece in WordPattern(pattern).pieces {
            let next: MarkdownPDF.Input.Inline = switch piece {
            case let .text(text): .text(text)
            case let .place(name): values[name] ?? .text("{\(name)}")
            }
            if case let .text(text) = next, case let .text(before)? = result.last {
                result[result.count - 1] = .text(before + text)
            } else {
                result.append(next)
            }
        }
        return result
    }
}
