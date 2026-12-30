import Foundation
import MathTypeset

struct PDFTextRun {
    var text: String
    var font: StandardFont
    var size: Double
    var color: MarkdownPDF.Style.Color
    var underline: Bool
    var strikethrough: Bool
    /// Where the run leads. What ``Swift/String/linkAddress`` does not allow never gets here, whoever sets it.
    var linkDestination: String? {
        didSet { linkDestination = linkDestination?.linkAddress }
    }

    var baselineOffset: Double
    var namedDestination: String?

    /// Set on the zero-width run an `{{index: term}}` marker becomes. The run draws
    /// nothing; the renderer records the page it lands on for the index.
    var indexTerm: String?

    /// How the letters of the face are drawn. It changes no width.
    var lettering = Lettering.plain

    /// Whether this run's text is searched for index terms. Inline code and math
    /// are not.
    var isIndexable = true

    /// When set, this run is drawn as a laid-out inline math box (a fraction,
    /// radical, or similar 2D construct) rather than as text. The run's `text`
    /// holds the readable linearization used as the box's ActualText for
    /// extraction, and its advance width is the box width.
    var inlineMathBox: MathTypeset.Layout.Box?

    /// The picture this run is, if it is one. The `text` holds its words.
    var picture: Picture?

    /// The inline formula or picture this run is a piece of, if it is one.
    var formula: Formula?

    /// The direction of the paragraph the run is of, when the paragraph holds text from right to left. Each of its lines has this one, whatever
    /// the line begins with.
    var paragraphDirection: BidiParagraphOrdering.Direction?

    /// The level the paragraph gives each scalar of the text, or the one object that stands for a formula, when the paragraph holds text from right to left
    /// and has several lines. Only for this text: a copy with another one has none.
    var bidiLevels: [UInt8?]?

    init(
        text: String,
        font: StandardFont,
        size: Double,
        color: MarkdownPDF.Style.Color = .black,
        underline: Bool = false,
        strikethrough: Bool = false,
        linkDestination: String? = nil,
        baselineOffset: Double = 0,
        namedDestination: String? = nil,
        inlineMathBox: MathTypeset.Layout.Box? = nil,
        isIndexable: Bool = true,
    ) {
        // Strip the invisible default-ignorable format controls up front (the BOM,
        // the zero-width joiners, the word joiner, the soft hyphen, the bidi
        // controls, the variation selectors, ...). They carry no glyph, and they
        // reach text runs pasted from web pages mid-document. On the embedded path
        // a cmap that omits them aborts the whole render with `missingGlyph`; the
        // base-14 path drew them as `?`. Removing them here keeps width, glyphs,
        // and the ActualText span consistent. The filter works at the scalar level,
        // so a control fused into a composed grapheme (`\u{FEFF}\u{0301}`) is
        // removed too, where a grapheme-aware replace would leave it to abort
        // downstream.
        self.text = PDFTextEncoding.strippingInvisibleFormatControls(text)
        self.font = font
        self.size = size
        self.color = color
        self.underline = underline
        self.strikethrough = strikethrough
        self.linkDestination = linkDestination?.linkAddress
        self.baselineOffset = baselineOffset
        self.namedDestination = namedDestination
        self.inlineMathBox = inlineMathBox
        self.isIndexable = isIndexable
    }

    func width(fontSet: MarkdownPDF.Render.Options.FontSet) -> Double {
        if let inlineMathBox {
            return inlineMathBox.width
        }
        if let picture {
            return picture.width
        }
        return font.width(of: portableText, size: size, fontSet: fontSet)
    }

    var portableText: String {
        PDFTextEncoding.portableText(for: text)
    }
}

extension PDFTextRun {
    /// Whether the run is a formula or a piece of one, which the ordering of a line sees as one object.
    var isObjectInText: Bool {
        isBox || formula != nil
    }

    /// Whether the run is drawn as one thing with a size of its own, not as its text.
    var isBox: Bool {
        inlineMathBox != nil || picture != nil
    }

    /// The text the ordering of a line sees.
    var textToOrder: String {
        isObjectInText ? "\u{FFFC}" : text
    }
}
