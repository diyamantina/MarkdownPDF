import MarkdownPDFCode

/// The colours of a block of code, laid over lines that are already broken.
struct CodeColours {
    private let language: String?
    private let theme: MarkdownPDF.Render.Options.CodeSyntaxTheme

    /// Nil when the block names no language that is known, or when code is not coloured.
    init?(info: String?, options: MarkdownPDF.Render.Options) {
        guard options.codeSyntaxHighlighting.isEnabled, MarkdownPDF.Code.knows(info) else {
            return nil
        }
        language = info
        theme = options.theme.codeSyntax
    }

    /// The drawn lines of each source line, coloured, one after the other. The text of every line stays what it is.
    func applied(to lines: [[[PDFTextRun]]], source: [String]) -> [[PDFTextRun]] {
        var pieces = (MarkdownPDF.Code.pieces(of: source.joined(separator: "\n"), language: language) ?? [])[...]
        var start = 0
        var coloured: [[PDFTextRun]] = []
        for (line, drawn) in zip(source, lines) {
            var place = line.utf8.startIndex
            // What the rest of the line does not have. Remembered, so that a line is walked once for each such sign.
            var absent: Set<Unicode.Scalar> = []
            for runs in drawn {
                coloured.append(runs.flatMap { run in
                    self.runs(of: run, in: line, from: &place, absent: &absent, lineStart: start, pieces: &pieces)
                })
            }
            start += line.utf8.count + 1
        }
        return coloured
    }

    /// Cuts a run where the kind changes. The run may leave out characters of the line: blanks at a break, and signs without a glyph.
    private func runs(
        of run: PDFTextRun,
        in line: String,
        from place: inout String.Index,
        absent: inout Set<Unicode.Scalar>,
        lineStart: Int,
        pieces: inout ArraySlice<MarkdownPDF.Code.Piece>,
    ) -> [PDFTextRun] {
        var parts: [(text: String.UnicodeScalarView, look: Look)] = []
        for scalar in run.text.unicodeScalars {
            var found = absent.contains(scalar) ? line.unicodeScalars.endIndex : place
            while found < line.unicodeScalars.endIndex, line.unicodeScalars[found] != scalar {
                found = line.unicodeScalars.index(after: found)
            }
            // A sign the line does not have keeps the kind before it, and the place.
            if found < line.unicodeScalars.endIndex {
                place = found
            } else {
                absent.insert(scalar)
            }
            let offset = lineStart + line.utf8.distance(from: line.utf8.startIndex, to: place)
            while let piece = pieces.first, piece.range.upperBound <= offset {
                pieces.removeFirst()
            }
            let look = look(of: pieces.first?.kind ?? .text)
            // A mark belongs to the letter before it. A blank shows no colour. A low line alone goes with the sign before it: as a piece of its own it
            // stands so low that the reader of macOS takes it for another line, and copied text breaks there.
            let isLowLine = scalar == "_" && pieces.first?.range.count == 1
            if parts.count == 1, String(parts[0].text) == "_", scalar != " " {
                // At the start of a run it goes with the sign after it.
                parts[0].text.append(scalar)
                parts[0].look = look
            } else if let last = parts.last, last.look == look || scalar == " " || isLowLine || scalar.properties.isGraphemeExtend {
                parts[parts.count - 1].text.append(scalar)
            } else {
                parts.append((String.UnicodeScalarView([scalar]), look))
            }
            if found < line.unicodeScalars.endIndex {
                place = line.unicodeScalars.index(after: found)
            }
        }
        return parts.map { part in
            var piece = run.withText(String(part.text))
            piece.color = part.look.color
            piece.lettering = part.look.lettering
            return piece
        }
    }

    private struct Look: Equatable {
        var color: MarkdownPDF.Style.Color
        var lettering: PDFTextRun.Lettering
    }

    private func look(of kind: MarkdownPDF.Code.Kind) -> Look {
        Look(color: theme.color(for: kind), lettering: Self.lettering(of: kind))
    }

    /// What tells two kinds apart on a page printed in grey.
    static func lettering(of kind: MarkdownPDF.Code.Kind) -> PDFTextRun.Lettering {
        switch kind {
        case .keyword: .bold
        case .comment: .slanted
        default: .plain
        }
    }
}
