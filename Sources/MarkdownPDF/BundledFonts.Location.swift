import Foundation

extension BundledFonts {
    /// Where the bundled font files are read from.
    ///
    /// A host finds them through the package resource bundle. On WASI `Bundle(url:)` returns nil for a resource folder that is there and
    /// readable (MEASURED with a wasm32 probe under wasmkit: `FileManager` lists the folder and `Data(contentsOf:)` reads a font in it,
    /// `Bundle(url:)` of the same folder is nil), so the font files are read straight from the `Fonts` folder by URL.
    enum Location {
        case bundle(Bundle)
        case folder(URL)

        /// The file of a font, or nil if it is not there.
        func url(forResource name: String, withExtension fileExtension: String) -> URL? {
            switch self {
            case let .bundle(bundle):
                bundle.url(forResource: name, withExtension: fileExtension, subdirectory: "Fonts")
            case let .folder(directory):
                {
                    let file = directory.appendingPathComponent("\(name).\(fileExtension)")
                    return FileManager.default.fileExists(atPath: file.path) ? file : nil
                }()
            }
        }
    }
}
