import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect.Reader {
    /// Something wrong with the structure of a file, found by ``structureIssues(in:)``.
    struct StructureIssue: Equatable, Sendable, CustomStringConvertible {
        /// The number of the object the issue is in, or nil when it is about the file as a whole.
        public var object: Int?
        /// What is wrong.
        public var message: String

        /// The message, after the object's number when there is one.
        public var description: String {
            object.map { "object \($0): \(message)" } ?? message
        }
    }
}
