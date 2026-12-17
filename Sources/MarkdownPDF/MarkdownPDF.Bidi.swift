extension MarkdownPDF {
    /// Text of two directions: the order in which a line of Hebrew or Arabic with something else in it stands on the page.
    enum Bidi {
        /// The scalar whose glyph is the mirror image of this one's, for a place that runs from right to left (rule L4).
        static func mirrored(_ scalar: UnicodeScalar) -> UnicodeScalar? {
            Tables.mirrored[scalar.value].flatMap(UnicodeScalar.init)
        }

        /// A number of its own for each scalar with a mirror image, from 1 in the order of the scalars.
        static func mirroredNumber(of scalar: UnicodeScalar) -> UInt16? {
            mirroredNumbers[scalar.value]
        }

        private static let mirroredNumbers = Dictionary(uniqueKeysWithValues: zip(Tables.mirrored.keys.sorted(), UInt16(1)...))
    }
}
