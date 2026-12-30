import Foundation

public extension MarkdownPDF.Render.Report {
    /// A picture that is not drawn. Its words are on the page in its place, or its address when it has none. The rest of the document is drawn.
    struct LostPicture: Equatable, Sendable {
        /// Why it is not drawn.
        public var reason: Reason
        /// The words written for it, or empty.
        public var words: String
        /// Where its file is, as written.
        public var address: String
        /// The position of the source that holds the picture, from 1. Text of your own for the colophon counts as one more source, after the last.
        public var source: Int
        /// The position of the picture among all the pictures of its source, from 1.
        public var position: Int

        /// An entry from its parts.
        public init(reason: Reason, words: String, address: String, source: Int, position: Int) {
            self.reason = reason
            self.words = words
            self.address = address
            self.source = source
            self.position = position
        }

        /// What happened to the picture, in a sentence for the writer of the document.
        public var sentence: String {
            let place = "picture \(position) of source \(source)"
            let name = words.isEmpty ? "The picture \(address) (\(place))" : "The picture \"\(words)\" (\(address), \(place))"
            return switch reason {
            case .withinText: "\(name) is not drawn: it stands among words, in a heading, in a table or in a note."
            case .remote: "\(name) is not drawn: it is on the web."
            case .unreadable: "\(name) is not drawn: its file cannot be read."
            case .unsupported: "\(name) is not drawn: its file is no JPEG or PNG, or it is damaged."
            }
        }
    }
}
