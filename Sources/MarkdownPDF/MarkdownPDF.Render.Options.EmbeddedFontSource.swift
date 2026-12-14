import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Custom font data for one Markdown text role.
    ///
    /// MarkdownPDF never discovers system fonts in the portable renderer. Pass
    /// complete font data here to use a custom face instead of the bundled DejaVu
    /// or base-font paths. A TrueType (`glyf`) font embeds as a subsetted Type 0 /
    /// CIDFontType2 font; an OpenType/CFF (`OTTO`, PostScript outlines) font embeds
    /// whole as a Type 0 / CIDFontType0 font. The caller remains responsible for
    /// the custom font's license, and rendering rejects fonts whose OS/2 embedding
    /// bits forbid the profile.
    struct EmbeddedFontSource: Equatable, Sendable {
        /// The bytes of the whole font file.
        public var data: Data
        /// The name the face is given in the PDF, or nil for one taken from the renderer.
        public var baseName: String?
        /// The face to select from a TrueType/OpenType Collection (`.ttc`/`.otc`).
        /// Ignored for a single-face font. Defaults to 0, the first face. Many system
        /// CJK/Arabic/Hebrew fonts ship as collections; a collection that bundles
        /// several weights exposes each as a face, so pass the index of the weight
        /// this role needs. The selected face may be a TrueType (`glyf`) or an
        /// OpenType/CFF (`OTTO`) outline font.
        public var faceIndex: Int

        /// A face from a font file's bytes.
        public init(data: Data, baseName: String? = nil, faceIndex: Int = 0) {
            self.data = data
            self.baseName = baseName
            self.faceIndex = faceIndex
        }
    }
}
