import Foundation
@_exported import MarkdownPDFNamespace

public extension MarkdownPDF.Render {
    struct Options: Equatable, Sendable {
        public var pageSize: PageSize
        public var margins: Margins
        public var baseFontSize: Double
        public var fontSet: FontSet
        public var embeddedFonts: EmbeddedFonts
        public var title: String?
        public var tableOfContents: TableOfContents
        public var codeSyntaxHighlighting: CodeSyntaxHighlighting
        public var mathTypesetting: MathTypesetting
        public var theme: Theme
        public var streamCompression: StreamCompression
        public var taggedPDF: MarkdownPDF.Render.Options.Tagged
        public var conformance: Conformance

        /// Leaves out an emoji that no embedded face can draw, with the space that set it apart, instead of drawing the face's
        /// missing-glyph box (an emoji the bundled colour face cannot draw either: one it can draw is drawn). Off by default, so the text stays as written and extractable;
        /// a caller that prints articles turns it on. A missing glyph that is not an emoji is still drawn as the box.
        public var omitUndrawableEmoji: Bool

        /// What a render does with a character that no embedded face draws (the check mark of a stripped deployment that lost its font bundle, an emoji no
        /// face has). The default `.report` draws what it can and leaves the list to ``MarkdownPDF/Render/Engine/renderWithReport(markdown:assetsBaseURL:)``;
        /// `.fail` makes the render throw ``MarkdownPDF/Render/Failure/undrawnCharacters(_:)``, so a build that would print wrong letters fails instead.
        public var undrawnCharacters: MarkdownPDF.Render.UndrawnPolicy = .report

        /// The tallest a standalone image may be drawn, as a fraction of the page height.
        ///
        /// The default of `0.45` keeps a figure from filling a document page and
        /// preserves existing output. Slide-sized pages can raise it so a picture fills
        /// the slide. The renderer clamps the value to `0.05...1`, and an image is never
        /// scaled above its native size or taller than the content area.
        public var imageMaxHeightFraction: Double

        /// The deepest heading level that gets an entry in the PDF outline.
        ///
        /// The default of `6` puts every heading in the outline, which preserves existing
        /// output. A smaller value keeps deeper headings out of the outline: with `2`,
        /// level-three headings and below are drawn on the page but have no outline
        /// entry, and they stay valid targets for internal links. The renderer clamps the
        /// value to `1...6`.
        public var outlineMaxHeadingLevel: Int

        /// A multiplier applied to the line height of every text element.
        ///
        /// Paragraphs, lists, headings, block quotes, table cells, code blocks, footnotes,
        /// and display math each have a line height set by the theme, through
        /// ``ElementStyle/lineHeightMultiplier``, and this value scales all of them together:
        /// an element's line height is its font size times its multiplier times this scale. The default of `1` keeps the theme's own spacing and
        /// preserves existing output byte for byte. A value above `1` loosens the lines, as
        /// in a contract that is meant to be read and marked up; a value below `1` tightens
        /// them. The renderer clamps the value to `0.5 ... 3` and uses the default for a
        /// value that is not finite.
        public var lineHeightScale: Double

        /// Whether a heading's destination is the top of its page instead of the heading itself.
        ///
        /// The default of `false` keeps the destination at the heading, which is right for a
        /// document where a heading sits in the middle of a page. A deck, where each page is
        /// one slide, sets it to `true`: a viewer that follows an outline entry or highlights
        /// the entry for the page on screen then lands on the page, not just below its top.
        /// The setting moves the destination of every heading, in the outline and for links.
        public var headingDestinationsAtPageTop: Bool

        /// Page number footers. The default is ``PageNumbers/disabled``.
        public var pageNumbers: PageNumbers

        /// The back-of-book index. The default is ``Index/disabled``.
        public var index: Index

        /// The document author, written to the Info dictionary `/Author` and to the XMP
        /// packet as `dc:creator`. Leading and trailing whitespace is trimmed and an
        /// empty value writes nothing. The default is nil.
        public var author: String?

        /// A full-page cover as physical page 1. The default is ``Cover/disabled``.
        public var cover: Cover

        /// Drops HTML comments before parsing. The default is
        /// ``IgnoreHTMLComments/disabled``.
        public var ignoreHTMLComments: IgnoreHTMLComments

        /// A colophon after the index, as the last pages. The default is
        /// ``Colophon/disabled``.
        public var colophon: Colophon

        /// How the Info `/Title` and `/Author`, the outline titles and the alternate
        /// descriptions of a tagged PDF are written. The default is
        /// ``DocumentStrings/unicode``, which keeps every character (an emoji, an em dash);
        /// ``DocumentStrings/winAnsi`` writes the 8-bit output of versions before 0.16.0.
        public var documentStrings: DocumentStrings

        /// What stays on one page when it fits on one: nothing, list items, sections or
        /// both. The default is empty, which preserves existing output byte for byte.
        public var keepTogether: KeepTogether

        /// The address of the page, post or file this document was made from, written to the Info dictionary
        /// as the custom key `/Source` and to the XMP packet as `dc:source`. The text is kept as given
        /// (parentheses, a backslash, any Unicode); only leading and trailing whitespace is trimmed and an
        /// empty value writes nothing. A reader finds the address in the metadata without parsing the pages.
        /// The default is nil, which leaves the output byte for byte what it was.
        public var sourceURL: String?

        /// The document subject, written to the Info dictionary `/Subject` and to the XMP packet as
        /// `dc:description`. Trimmed; empty writes nothing. The default is nil.
        public var subject: String?

        /// The document keywords as one text, written to the Info dictionary `/Keywords` and to the XMP
        /// packet as `pdf:Keywords`. Trimmed; empty writes nothing. The default is nil.
        public var keywords: String?

        public init(
            pageSize: PageSize = .a4,
            margins: Margins = .standard,
            baseFontSize: Double = 11,
            fontSet: FontSet = .pdfBase,
            embeddedFonts: EmbeddedFonts = .disabled,
            title: String? = nil,
            tableOfContents: TableOfContents = .disabled,
            codeSyntaxHighlighting: CodeSyntaxHighlighting = .disabled,
            mathTypesetting: MathTypesetting = .disabled,
            theme: Theme = .default,
            streamCompression: StreamCompression = .disabled,
            taggedPDF: MarkdownPDF.Render.Options.Tagged = .disabled,
            conformance: Conformance = .none,
            imageMaxHeightFraction: Double = Self.defaultImageMaxHeightFraction,
            outlineMaxHeadingLevel: Int = Self.defaultOutlineMaxHeadingLevel,
            headingDestinationsAtPageTop: Bool = false,
            pageNumbers: PageNumbers = .disabled,
            index: Index = .disabled,
            author: String? = nil,
            cover: Cover = .disabled,
            ignoreHTMLComments: IgnoreHTMLComments = .disabled,
            colophon: Colophon = .disabled,
            lineHeightScale: Double = Self.defaultLineHeightScale,
            documentStrings: DocumentStrings = .unicode,
            keepTogether: KeepTogether = [],
            omitUndrawableEmoji: Bool = false,
            sourceURL: String? = nil,
            subject: String? = nil,
            keywords: String? = nil,
        ) {
            self.sourceURL = sourceURL
            self.subject = subject
            self.keywords = keywords
            self.omitUndrawableEmoji = omitUndrawableEmoji
            self.pageSize = pageSize
            self.margins = margins
            self.baseFontSize = baseFontSize
            self.fontSet = fontSet
            self.embeddedFonts = embeddedFonts
            self.title = title
            self.tableOfContents = tableOfContents
            self.codeSyntaxHighlighting = codeSyntaxHighlighting
            self.mathTypesetting = mathTypesetting
            self.theme = theme
            self.streamCompression = streamCompression
            self.taggedPDF = taggedPDF
            self.conformance = conformance
            self.imageMaxHeightFraction = imageMaxHeightFraction
            self.outlineMaxHeadingLevel = outlineMaxHeadingLevel
            self.headingDestinationsAtPageTop = headingDestinationsAtPageTop
            self.pageNumbers = pageNumbers
            self.index = index
            self.author = author
            self.cover = cover
            self.ignoreHTMLComments = ignoreHTMLComments
            self.colophon = colophon
            self.lineHeightScale = lineHeightScale
            self.documentStrings = documentStrings
            self.keepTogether = keepTogether
        }

        /// The standalone image height cap used when none is given.
        public static let defaultImageMaxHeightFraction = 0.45

        /// The outline depth used when none is given: every heading level.
        public static let defaultOutlineMaxHeadingLevel = 6

        /// The line height scale used when none is given: the theme's own spacing.
        public static let defaultLineHeightScale = 1.0

        /// The range the renderer clamps ``lineHeightScale`` to.
        public static let lineHeightScaleRange = 0.5 ... 3.0
    }
}
