import Foundation
@testable import MarkdownPDF
import Testing

/// The lookup the WASI build uses to find the bundled font files (`BundledFonts.Location.folder`). `Bundle(url:)` is nil there for a folder
/// that is present and readable, so the files are found by URL. This runs on the host; the same lookup running inside a wasm32 module
/// is checked by `scripts/check-wasm32.sh --run`.
@Suite("Bundled font folder lookup")
struct BundledFontsLocationTests {
    private func makeFolder(with names: [String]) throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("BundledFontsLocationTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in names {
            try Data("font".utf8).write(to: folder.appendingPathComponent(name))
        }
        return folder
    }

    @Test("A font file in the folder is found by name and extension")
    func findsAPresentFile() throws {
        let folder = try makeFolder(with: ["DejaVuSans.ttf", "latinmodern-math.otf"])
        defer { try? FileManager.default.removeItem(at: folder) }
        let location = BundledFonts.Location.folder(folder)

        #expect(location.url(forResource: "DejaVuSans", withExtension: "ttf") == folder.appendingPathComponent("DejaVuSans.ttf"))
        #expect(location.url(forResource: "latinmodern-math", withExtension: "otf") == folder.appendingPathComponent("latinmodern-math.otf"))
    }

    @Test("A planted missing font file is not found, and a file with another extension is not taken for it")
    func missingFileIsNil() throws {
        let folder = try makeFolder(with: ["DejaVuSans.ttf"])
        defer { try? FileManager.default.removeItem(at: folder) }
        let location = BundledFonts.Location.folder(folder)

        #expect(location.url(forResource: "Twemoji", withExtension: "ttf") == nil)
        #expect(location.url(forResource: "DejaVuSans", withExtension: "otf") == nil)
    }
}
