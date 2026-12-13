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
        /// The most bytes of objects one read goes over, an object counted each time a reference asks for it.
        var parsedBytes = Int.max
    }

    /// What a read has used of its limits. A class, so that every copy of the object store counts into the same one.
    final class Budget {
        let limits: Limits
        private var decodedBytes = 0
        private var namedCodes = 0
        private var parsedBytes = 0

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

        func parsed(_ count: Int) throws {
            guard count <= limits.parsedBytes - parsedBytes else {
                throw MarkdownPDF.Inspect.Reader.ReadError.malformed("the objects of the file are read over more than \(limits.parsedBytes) bytes")
            }
            parsedBytes += count
        }

        var streamTooLarge: MarkdownPDF.Inspect.Reader.ReadError {
            .malformed("a stream decodes to more than \(limits.streamBytes) bytes")
        }
    }
}

extension PDFReadObjects.Limits {
    /// The limits for a file of `inputBytes` bytes: each total is a floor plus so much for every byte of the file, under its
    /// ceiling. Deflate expands at most about 1032 times, so a file that decodes each of its streams once stays under 2048.
    init(inputBytes: Int) {
        /// Divided, not multiplied first: the product could overflow, and `Int` is 32 bits on wasm32.
        func total(_ floor: Int, _ perByte: Int, under ceiling: Int) -> Int {
            inputBytes <= (ceiling - floor) / perByte ? floor + inputBytes * perByte : ceiling
        }
        self.init()
        decodedBytes = total(16 << 20, 2048, under: decodedBytes)
        namedCodes = total(1 << 18, 64, under: namedCodes)
        parsedBytes = total(16 << 20, 64, under: parsedBytes)
    }
}
