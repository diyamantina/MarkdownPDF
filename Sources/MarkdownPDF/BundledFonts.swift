import Foundation

public extension MarkdownPDF.Render.Options.EmbeddedFonts {
    /// The DejaVu Sans faces bundled with MarkdownPDF.
    ///
    /// The regular, bold, oblique, and monospaced roles are loaded once from the
    /// package resource bundle. If an installation omits those resources, this
    /// value degrades to ``disabled`` and the renderer retains its base-font path.
    static let dejaVu = BundledFonts.dejaVu
}

enum BundledFonts {
    static let dejaVu: MarkdownPDF.Render.Options.EmbeddedFonts = {
        guard let bundle = resourceBundle else {
            return .disabled
        }
        do {
            return try MarkdownPDF.Render.Options.EmbeddedFonts(
                regular: source(named: "DejaVuSans", in: bundle),
                bold: source(named: "DejaVuSans-Bold", in: bundle),
                italic: source(named: "DejaVuSans-Oblique", in: bundle),
                monospaced: source(named: "DejaVuSansMono", in: bundle),
            )
        } catch {
            return .disabled
        }
    }()

    /// The Latin Modern Math face bundled with MarkdownPDF, the same math font the TileDown site draws its formulas with
    /// (GUST Font License). It is used for typeset formulas only, and nil if an installation omits the resource.
    static let latinModernMath: MarkdownPDF.Render.Options.EmbeddedFontSource? = {
        guard let bundle = resourceBundle else {
            return nil
        }
        return try? source(named: "latinmodern-math", extension: "otf", in: bundle)
    }()

    /// The Twemoji colour face bundled with MarkdownPDF (a COLR/CPAL version 0 build of the Twemoji 17.0.3 art, Emoji 17.0; the art is CC BY 4.0, see
    /// `LICENSE-Twemoji.txt`). It draws emoji only, and is nil if an installation omits the resource.
    static let twemoji: MarkdownPDF.Render.Options.EmbeddedFontSource? = {
        guard let bundle = resourceBundle else {
            return nil
        }
        return try? source(named: "Twemoji", in: bundle)
    }()

    /// The bundled colour emoji face, read once for the process (nil if the resource is absent or unreadable).
    static let colorEmoji: ColorEmojiFont? = twemoji.flatMap { try? ColorEmojiFont(source: $0) }

    /// The synthesized `Bundle.module` accessor terminates when its resource
    /// bundle is absent. Use it only after proving its preferred path exists, then
    /// fall back to the exact bundle beside a SwiftPM test executable. Loading the
    /// discovered test bundle directly keeps stripped deployments non-fatal.
    private static var resourceBundle: Location? {
        #if os(WASI)
            wasiFontFolder
        #else
            hostResourceBundle.map(Location.bundle)
        #endif
    }

    /// On WASI neither `Bundle.main` nor `Bundle.module` may be touched: Foundation's `Bundle.main` traps (`unreachable`) when the host has
    /// preopened no directory that is an ancestor of the module, and a browser page preopens none unless it is given one (MEASURED: the
    /// playground page, and wasmkit run with `--dir` set to the module's own folder). `Bundle(url:)` of the resource folder is nil there as
    /// well (see `Location`), so the `Fonts` folder is looked for beside the module, by the absolute path in the first argument, and read by
    /// URL. A program that is not given an absolute path (a browser passes just `mdpdf`), or whose host provides no such folder, has no
    /// bundled fonts, and the engine then keeps the base-font path exactly as it does when an installation omits the resources.
    private static var wasiFontFolder: Location? {
        guard let executable = CommandLine.arguments.first, executable.hasPrefix("/") else {
            return nil
        }
        let fonts = URL(fileURLWithPath: executable).deletingLastPathComponent()
            .appendingPathComponent(moduleBundleName, isDirectory: true)
            .appendingPathComponent("Fonts", isDirectory: true)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: fonts.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            return nil
        }
        return .folder(fonts)
    }

    private static var hostResourceBundle: Bundle? {
        let mainURL = Bundle.main.bundleURL.appendingPathComponent(
            moduleBundleName,
            isDirectory: true,
        )
        if Bundle(url: mainURL) != nil {
            return Bundle.module
        }

        for executableURL in swiftPMTestExecutableURLs {
            var root = executableURL
            for _ in 0 ..< 6 {
                let url = root.appendingPathComponent(moduleBundleName, isDirectory: true)
                if let bundle = Bundle(url: url) {
                    return bundle
                }
                root.deleteLastPathComponent()
            }
        }
        return nil
    }

    private static var moduleBundleName: String {
        #if canImport(Darwin)
            "MarkdownPDF_MarkdownPDF.bundle"
        #else
            "MarkdownPDF_MarkdownPDF.resources"
        #endif
    }

    private static var swiftPMTestExecutableURLs: [URL] {
        var paths: [String] = []
        let arguments = CommandLine.arguments
        if let executable = arguments.first,
           executable.split(separator: "/").contains(where: { $0.hasSuffix(".xctest") })
        {
            paths.append(executable)
        }
        for index in arguments.indices where arguments[index] == "--test-bundle-path" {
            let pathIndex = arguments.index(after: index)
            if pathIndex < arguments.endIndex {
                paths.append(arguments[pathIndex])
            }
        }
        return paths.filter { $0.hasPrefix("/") }.map { URL(fileURLWithPath: $0) }
    }

    private static func source(
        named name: String,
        extension fileExtension: String = "ttf",
        in bundle: Location,
    ) throws -> MarkdownPDF.Render.Options.EmbeddedFontSource {
        guard let url = bundle.url(forResource: name, withExtension: fileExtension) else {
            throw BundledFontError.missingResource
        }
        return try MarkdownPDF.Render.Options.EmbeddedFontSource(
            data: Data(contentsOf: url),
            baseName: name,
        )
    }
}

private enum BundledFontError: Error {
    case missingResource
}
