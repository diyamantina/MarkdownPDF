import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Embedded-font role mapping for the portable renderer.
    ///
    /// The default value is ``disabled``, which means no caller-selected font.
    /// Documents whose parsed text is entirely WinAnsi stay on PDF base fonts and
    /// emit no font program. When that default encounters a non-WinAnsi scalar,
    /// the renderer selects the bundled ``dejaVu`` roles for the whole document.
    /// Callers can also select ``dejaVu`` explicitly or provide custom sources.
    /// Each non-nil role is parsed, validated, and written directly in Swift on
    /// macOS and Linux. A `glyf` font is subsetted; a CFF font embeds whole. Roles
    /// left nil fall back to the matching standard PDF base-font role. This API
    /// does not perform macOS font discovery and does not imply iOS support.
    struct EmbeddedFonts: Equatable, Sendable {
        /// The face of ordinary text.
        public var regular: EmbeddedFontSource?
        /// The face of bold text.
        public var bold: EmbeddedFontSource?
        /// The face of italic text.
        public var italic: EmbeddedFontSource?
        /// The face of code.
        public var monospaced: EmbeddedFontSource?
        /// The face of typeset formulas only, with a MATH table. With none, a document whose formulas need symbols the
        /// base fonts lack (an integral, an infinity, a Greek letter) uses the bundled Latin Modern Math for them.
        public var math: EmbeddedFontSource?
        /// The face of colour emoji (a `COLR` version 0 and `CPAL` font such as Twemoji): an emoji the text faces cannot draw is drawn from it as
        /// stacked layers in palette colours. With none, an emoji is drawn by the text face or left out under ``MarkdownPDF/Render/Options/omitUndrawableEmoji``.
        public var emoji: EmbeddedFontSource?

        /// The faces given, role by role.
        public init(
            regular: EmbeddedFontSource? = nil,
            bold: EmbeddedFontSource? = nil,
            italic: EmbeddedFontSource? = nil,
            monospaced: EmbeddedFontSource? = nil,
            math: EmbeddedFontSource? = nil,
            emoji: EmbeddedFontSource? = nil,
        ) {
            self.regular = regular
            self.bold = bold
            self.italic = italic
            self.monospaced = monospaced
            self.math = math
            self.emoji = emoji
        }

        /// True when no face is embedded for any role of text (a math face does not count: it is for formulas only).
        var hasNoTextFaces: Bool {
            regular == nil && bold == nil && italic == nil && monospaced == nil
        }

        /// No face chosen by the caller.
        public static let disabled = EmbeddedFonts()

        /// One face for every role of text.
        public static func allRoles(_ source: EmbeddedFontSource) -> EmbeddedFonts {
            EmbeddedFonts(
                regular: source,
                bold: source,
                italic: source,
                monospaced: source,
            )
        }
    }
}
