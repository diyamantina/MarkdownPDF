extension PDFTextRun {
    /// A picture within a line. It is one piece: nothing cuts it, and the ordering of a line sees one object.
    struct Picture {
        var image: PDFImage
        /// What tells it from the other pictures of the render, so that one drawn twice is in the file once.
        var key: ImageSupply.Key
        /// Whether it is decoration, which assistive technology skips.
        var isDecorative: Bool
        var width: Double
        /// Its whole height, of which `depth` stands below the line of the letters.
        var height: Double
        var depth: Double

        /// The picture beside letters of the size `size`: as large as it is, a pixel a point, but no higher than from the feet of the letters to a
        /// little above their heads. A line of any style has that much room.
        init(image: PDFImage, key: ImageSupply.Key, isDecorative: Bool, besideLettersOf size: Double) {
            (self.image, self.key, self.isDecorative) = (image, key, isDecorative)
            let scale = min(1, size * 1.15 / Double(image.height))
            width = Double(image.width) * scale
            height = Double(image.height) * scale
            depth = max(0, height - size * 0.95)
        }

        /// The same picture, no wider than `limit`.
        func narrowed(to limit: Double) -> Picture {
            guard width > limit else {
                return self
            }
            var picture = self
            let scale = limit / width
            (picture.width, picture.height, picture.depth) = (limit, height * scale, depth * scale)
            return picture
        }
    }
}
