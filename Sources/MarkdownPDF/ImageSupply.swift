import Foundation

/// Where the pictures of one source come from: the bytes given with it, by address, and for every other address its folder.
struct ImageSupply {
    /// The folder relative paths resolve against, or nil for the working directory.
    var folder: URL?
    /// The bytes of a picture by its address, exactly as the Markdown writes it.
    var given: [String: Data] = [:]
    /// The position of the source. Two sources can give different pictures under one address.
    var source = 0

    /// Whether the picture is on the web and was not given: nothing is loaded from there.
    func leavesOnTheWeb(_ address: String) -> Bool {
        (address.hasPrefix("http://") || address.hasPrefix("https://")) && given[address] == nil
    }

    /// What tells the picture at `address` from every other one of the render.
    func key(of address: String) -> Key {
        given[address] == nil ? .file(PDFImage.resolvedURL(source: address, baseURL: folder)) : .given(source: source, address: address)
    }

    /// The picture at `address`, read and decoded, without a name.
    func load(_ address: String) throws -> PDFImage {
        guard let data = given[address] else {
            return try PDFImage.load(source: address, baseURL: folder, name: "")
        }
        guard let image = PDFImage.decode(data: data, name: "") else {
            throw MarkdownPDF.Render.Failure.unsupportedImage(address)
        }
        return image
    }

    /// One picture of a render.
    enum Key: Hashable {
        case file(URL)
        case given(source: Int, address: String)
    }
}
