extension MarkdownPDF.Bidi {
    /// A bracket that can be one of a pair (definitions BD14 and BD15).
    enum Bracket: Equatable {
        /// Opens a pair that ends with the scalar named.
        case opening(closing: UInt32)
        case closing(UInt32)

        private static let closing = Set(Tables.closingBrackets.values.map(canonical))

        init?(_ scalar: UnicodeScalar) {
            if let closing = Tables.closingBrackets[scalar.value] {
                self = .opening(closing: Self.canonical(closing))
            } else if Self.closing.contains(Self.canonical(scalar.value)) {
                self = .closing(Self.canonical(scalar.value))
            } else {
                return nil
            }
        }

        /// The angle brackets stand twice in Unicode: U+232A is canonically U+3009.
        private static func canonical(_ value: UInt32) -> UInt32 {
            value == 0x232A ? 0x3009 : value
        }
    }
}
