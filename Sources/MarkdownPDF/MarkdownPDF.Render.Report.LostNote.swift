import Foundation

public extension MarkdownPDF.Render.Report {
    /// A note of the document, `[^label]: Its text.`, whose text is on no page. The rest of the document is drawn.
    struct LostNote: Equatable, Sendable {
        /// Why its text is not drawn.
        public var reason: Reason
        /// The label as written, without its brackets and its `^`.
        public var label: String
        /// The position of the source that holds the note, from 1. Text of your own for the colophon counts as one more source, after the last.
        public var source: Int
        /// The position of the note among all the notes of its source, from 1.
        public var position: Int
        /// The first words of the note, to find it by.
        public var opening: String

        /// An entry from its parts.
        public init(reason: Reason, label: String, source: Int, position: Int, opening: String) {
            self.reason = reason
            self.label = label
            self.source = source
            self.position = position
            self.opening = opening
        }

        /// What happened to the note, in a sentence for the writer of the document.
        public var sentence: String {
            let note = "The note [^\(label)] that begins \"\(opening)\" is not in the document"
            let place = "note \(position) of source \(source)"
            return switch reason {
            case .labelIsTaken: "\(note) (\(place)): an earlier note has the same label."
            case .notReferenced: "\(note) (\(place)): nothing refers to it."
            }
        }
    }
}
