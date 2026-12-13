import Foundation
import Testing

/// Issue file `2026-12-13-tests-that-need-a-system-font-pass-when-it-is-absent`: a test that needs a system font is
/// skipped with its reason when the font is absent. Two things hold that: no other test file names a system font
/// path, and reading an absent font throws.
@Suite("System fonts of the tests")
struct SystemFontTests {
    /// The test files that name the macOS system font folder themselves. A font a person installs (the optional
    /// DejaVu of the renderer tests) is looked for in other folders and has its own skip reason.
    static func offenders(in files: [String: String]) -> [String] {
        let folder = "/System/Library/" + "Fonts"
        return files
            .filter { name, text in name != "SystemFont.swift" && text.contains(folder) }
            .keys
            .sorted()
    }

    @Test("only SystemFont names a system font path")
    func onlyOnePlace() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".swift") }
        let files = try Dictionary(uniqueKeysWithValues: names.map { name in
            try (name, String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8))
        })
        #expect(files.count > 100, "the test sources are not being read")
        #expect(Self.offenders(in: files) == [])
    }

    @Test("planted fault: a test file with its own font path is reported")
    func plantedPath() {
        let planted = ["SomeTests.swift": "let p = \"/System/Library/" + "Fonts/A.ttf\"", "Clean.swift": "let p = 1"]
        #expect(Self.offenders(in: planted) == ["SomeTests.swift"])
    }
}
