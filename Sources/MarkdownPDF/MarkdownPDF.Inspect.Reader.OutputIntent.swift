import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Inspect.Reader {
    /// An output intent of the catalog: the color space the document is meant for.
    public struct OutputIntent: Equatable, Sendable {
        /// The `/S` subtype, such as `GTS_PDFA1`.
        public var subtype: String
        /// The `/OutputConditionIdentifier`, such as `sRGB IEC61966-2.1`.
        public var outputConditionIdentifier: String?
        /// The number of color components of the embedded ICC profile (`/N`), or nil
        /// when the intent holds no profile stream.
        public var profileComponents: Int?
    }
}
