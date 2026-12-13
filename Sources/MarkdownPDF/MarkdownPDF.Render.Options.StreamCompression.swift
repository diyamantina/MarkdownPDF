import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Render.Options {
    /// Controls opt-in FlateDecode compression for PDF streams written by the
    /// portable renderer.
    ///
    /// The default value is ``disabled``. When enabled, page content streams and
    /// embedded FontFile2 streams are encoded with a Pure Swift zlib-wrapped
    /// DEFLATE profile only when the encoded bytes are smaller than the raw
    /// stream. Image streams keep their source filter and are not recompressed.
    public struct StreamCompression: Equatable, Sendable {
        public var isEnabled: Bool

        public init(isEnabled: Bool) {
            self.isEnabled = isEnabled
        }

        public static let disabled = StreamCompression(isEnabled: false)
        public static let enabled = StreamCompression(isEnabled: true)
    }
}
