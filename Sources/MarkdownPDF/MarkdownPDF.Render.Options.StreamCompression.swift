import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls opt-in FlateDecode compression for PDF streams written by the
    /// portable renderer.
    ///
    /// The default value is ``disabled``. When enabled, page content streams and
    /// embedded FontFile2 streams are encoded with a Pure Swift zlib-wrapped
    /// DEFLATE profile only when the encoded bytes are smaller than the raw
    /// stream. Image streams keep their source filter and are not recompressed.
    struct StreamCompression: Equatable, Sendable {
        /// Whether streams are compressed.
        public var isEnabled: Bool

        /// Compression on or off.
        public init(isEnabled: Bool) {
            self.isEnabled = isEnabled
        }

        /// Streams are written as they are.
        public static let disabled = StreamCompression(isEnabled: false)
        /// Streams are compressed where that makes them smaller.
        public static let enabled = StreamCompression(isEnabled: true)
    }
}
