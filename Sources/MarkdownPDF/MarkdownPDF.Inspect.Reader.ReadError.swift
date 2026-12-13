import MarkdownPDFNamespace
import Foundation

extension MarkdownPDF.Inspect.Reader {
    /// Why a file could not be read.
    public enum ReadError: Error, Equatable, CustomStringConvertible {
        /// The bytes are not the PDF syntax the reader expects at that place.
        case malformed(String)
        /// The file is a PDF, and uses something this reader does not read.
        case unsupported(String)

        public var description: String {
            switch self {
            case let .malformed(what): "the PDF is malformed: \(what)"
            case let .unsupported(what): "the PDF uses a feature this reader does not read: \(what)"
            }
        }
    }
}
