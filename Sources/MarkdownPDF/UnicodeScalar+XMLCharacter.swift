extension Unicode.Scalar {
    /// Whether XML 1.0 allows the character: the `Char` production (fifth edition, 2.2), that is U+0009, U+000A, U+000D, U+0020 to U+D7FF,
    /// U+E000 to U+FFFD and U+10000 to U+10FFFF. A control character, U+FFFE and U+FFFF are not allowed, not even as a character reference.
    ///
    /// The document's texts are kept to this set in the XMP packet and in the Info strings, so both agree: PDFDocEncoding leaves most of the
    /// controls undefined, and in a UTF-16BE text string U+001B opens a language escape (ISO 32000-1, 7.9.2.2 and Table D.2).
    var isXMLCharacter: Bool {
        switch value {
        case 0x9, 0xA, 0xD, 0x20 ... 0xD7FF, 0xE000 ... 0xFFFD, 0x10000 ... 0x10FFFF:
            true
        default:
            false
        }
    }
}
