import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    struct FontSet: Equatable, Sendable {
        public var regular: String
        public var bold: String
        public var italic: String
        public var monospaced: String
        public var subtype: String

        public init(
            regular: String,
            bold: String,
            italic: String,
            monospaced: String,
            subtype: String,
        ) {
            self.regular = regular
            self.bold = bold
            self.italic = italic
            self.monospaced = monospaced
            self.subtype = subtype
        }

        /// Apple system font *names* (SF Pro Text, SF Mono) written into the PDF
        /// font dictionaries.
        ///
        /// This is a names-only, best-effort, macOS-oriented convenience: it
        /// embeds no font data and commits no font binaries. The names resolve
        /// only where a reader can substitute the matching Apple fonts, so output
        /// is not portable to Linux readers and is not font embedding. Apple
        /// system fonts are license-restricted and intentionally never embedded.
        /// For portable, self-contained output use ``pdfBase`` or supply caller
        /// font data through ``MarkdownPDF/Render/Options/EmbeddedFonts``.
        public static let appleSystem = FontSet(
            regular: "SFProText-Regular",
            bold: "SFProText-Bold",
            italic: "SFProText-RegularItalic",
            monospaced: "SFMono-Regular",
            subtype: "TrueType",
        )

        public static let pdfBase = FontSet(
            regular: "Helvetica",
            bold: "Helvetica-Bold",
            italic: "Helvetica-Oblique",
            monospaced: "Courier",
            subtype: "Type1",
        )

        public static let pdfBaseMonospaced = FontSet(
            regular: "Courier",
            bold: "Courier-Bold",
            italic: "Courier-Oblique",
            monospaced: "Courier",
            subtype: "Type1",
        )
    }
}
