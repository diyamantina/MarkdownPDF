import Foundation

/// Decoded images shared by the layout passes of one render.
///
/// A table of contents or index makes the renderer lay the document out several
/// times. Reading and decoding a figure is by far the costliest step, and its
/// result does not depend on the pass, so the first pass stores it here and later
/// passes reuse it. A failed load is remembered too, so a missing file is read once.
/// The cache lives for one top-level render call and is never global.
final class PDFImageCache {
    private var entries: [ImageSupply.Key: Result<PDFImage, Error>] = [:]

    /// The image for `source`, read and decoded on first request. The returned
    /// image carries an empty resource name; the layout assigns its own.
    func image(source: String, from supply: ImageSupply) throws -> PDFImage {
        let key = supply.key(of: source)
        if let entry = entries[key] {
            return try entry.get()
        }

        let result = Result { try supply.load(source) }
        entries[key] = result
        return try result.get()
    }
}
