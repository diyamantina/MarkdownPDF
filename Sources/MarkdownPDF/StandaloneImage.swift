/// A picture that is all its paragraph holds, or all that the one link of its paragraph holds. It is drawn as large as the page allows, any other within its line.
struct StandaloneImage {
    var alt: String
    var source: String
    var title: String?
    /// The address of the link around the picture; nil without a link, and for a link that leads nowhere.
    var destination: String?

    init?(_ content: [MarkdownPDF.Input.Inline]) {
        guard content.count == 1 else {
            return nil
        }
        switch content[0] {
        case let .image(alt, source, title):
            (self.alt, self.source, self.title) = (alt, source, title)
        case let .link(children, destination, _):
            guard children.count == 1, case let .image(alt, source, title) = children[0] else {
                return nil
            }
            (self.alt, self.source, self.title) = (alt, source, title)
            self.destination = destination.linkAddress
        default:
            return nil
        }
    }
}
