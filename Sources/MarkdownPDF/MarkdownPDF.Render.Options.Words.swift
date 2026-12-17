import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// The words the library adds to a document: the headings, labels and spoken descriptions that its writer did not write.
    ///
    /// Without words of your own the language of the document chooses them, see ``MarkdownPDF/Render/Options/words``. To change one, start
    /// from a language and set it:
    ///
    /// ```swift
    /// var words = MarkdownPDF.Render.Options.Words.english
    /// words.footnotes = "Notes"
    /// options.words = words
    /// ```
    ///
    /// A sentence is a pattern with places in braces, such as `{title}`, so that each language can put the parts in its own order. A place
    /// that the sentence does not have is drawn as it stands.
    struct Words: Equatable, Sendable {
        /// The heading of the table of contents, when ``TableOfContents/title`` is empty.
        public var tableOfContents = "Table of Contents"
        /// The heading of the index, when ``Index/title`` is empty.
        public var index = "Index"
        /// The heading above the footnotes.
        public var footnotes = "Footnotes"
        /// The footer of ``PageNumbers/Format/ofTotal``. Places: `{page}`, `{total}`.
        public var pageOfTotal = "Page {page} of {total}"

        /// Spoken for the filled box of a task.
        public var done = "done"
        /// Spoken for the empty box of a task.
        public var notDone = "not done"

        /// Stands before the description of a picture that could not be loaded.
        public var image = "Image"
        /// Stands before the description of a picture from the web, which is not fetched.
        public var remoteImage = "Remote image"

        /// The outline entry of the cover, and its description without a title and an author.
        public var cover = "Cover"
        /// The description of the cover. Place: `{title}`.
        public var coverOfTitle = "Cover of {title}"
        /// The description of the cover. Place: `{author}`.
        public var coverByAuthor = "Cover by {author}"
        /// The description of the cover. Places: `{title}`, `{author}`.
        public var coverOfTitleByAuthor = "Cover of {title} by {author}"

        /// The description of a diagram.
        public var diagram = "Mermaid diagram"
        /// The description of a pie chart without a title.
        public var pieChart = "Pie chart"
        /// The description of a doughnut chart without a title.
        public var doughnutChart = "Doughnut chart"
        /// The description of a bar chart without a title.
        public var barChart = "Bar chart"
        /// The description of a line chart without a title.
        public var lineChart = "Line chart"
        /// The description of a scatter chart without a title.
        public var scatterChart = "Scatter chart"

        /// The description of a flow tile without a title and without arrows.
        public var flow = "Flow"
        /// The description of one arrow of a flow tile. Places: `{from}`, `{to}`.
        public var flowArrow = "{from} to {to}"
        /// The description of a progress tile without a label.
        public var progress = "Progress"
        /// The count of a progress tile. Places: `{value}`, `{max}`, `{percent}`.
        public var progressCount = "{value} of {max} ({percent}%)"
        /// The title of a callout tile without one.
        public var note = "Note"

        /// The heading of the default colophon.
        public var colophon = "Colophon"
        /// The first line of the default colophon. Places: `{title}`, `{author}`.
        public var colophonTitleByAuthor = "{title} by {author}."
        /// The first line of the default colophon without an author. Place: `{title}`.
        public var colophonTitle = "{title}."
        /// The first line of the default colophon without a title. Place: `{author}`.
        public var colophonByAuthor = "By {author}."
        /// The paragraph of the default colophon.
        public var colophonText = "This edition was typeset with MarkdownPDF, a pure Swift Markdown to PDF renderer written by "
            + "Mihaela Mihaljevic. MarkdownPDF parses the Markdown, lays out the pages and writes the PDF bytes itself, "
            + "with no browser, no word processor and no LaTeX."
        /// The last line of the default colophon. Place: `{address}`, a link.
        public var colophonSource = "MarkdownPDF is open source: {address}"

        /// The English words.
        public init() {}

        /// The words of a language, or nil when the library has none for it. `language` is a tag such as `hr` or `hr-HR`; the language in it
        /// counts, the region does not.
        public init?(language: String) {
            let name = language.prefix { $0 != "-" && $0 != "_" }.lowercased()
            switch name {
            case "en": self = .english
            case "hr": self = .croatian
            default: return nil
            }
        }

        /// The English words.
        public static let english = Words()
    }
}

extension MarkdownPDF.Render.Options {
    /// The words to write: the given ones, else those of the document's language, else the English ones.
    var wordsToWrite: Words {
        words ?? Words(language: taggedPDF.language) ?? .english
    }
}
