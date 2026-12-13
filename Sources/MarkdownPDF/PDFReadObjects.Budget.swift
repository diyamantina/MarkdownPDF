import Foundation

extension PDFReadObjects {
    /// The most one read may produce from a file. A few bytes of a file can stand for any amount of output, so without a bound a
    /// small file takes all the memory, or all the time, there is.
    struct Limits {
        /// The most bytes one stream decodes to: room for an uncompressed picture of 9000 by 9000 pixels.
        var streamBytes = 256 << 20
        /// The most bytes all the decoding of one read produces, a stream counted each time it is decoded.
        var decodedBytes = 1 << 30
        /// The most character codes the width tables and character maps of all fonts name together.
        var namedCodes = 1 << 22
    }

    /// What a read has used of its limits. A class, so that every copy of the object store counts into the same one.
    final class Budget {
        let limits: Limits
        private var decodedBytes = 0
        private var namedCodes = 0

        init(_ limits: Limits) {
            self.limits = limits
        }

        func decoded(_ count: Int) throws {
            guard count <= limits.streamBytes else {
                throw streamTooLarge
            }
            // Subtraction, not a sum, which could overflow.
            guard count <= limits.decodedBytes - decodedBytes else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the streams of the file decode to more than \(limits.decodedBytes) bytes")
            }
            decodedBytes += count
        }

        /// Asked before the codes are filled in, not after.
        func name(codes count: Int) throws {
            guard count <= limits.namedCodes - namedCodes else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the fonts of the file name more than \(limits.namedCodes) character codes")
            }
            namedCodes += count
        }

        var streamTooLarge: MarkdownPDF.Inspect.Reader.ReadError {
            .malformed("a stream decodes to more than \(limits.streamBytes) bytes")
        }
    }
}
