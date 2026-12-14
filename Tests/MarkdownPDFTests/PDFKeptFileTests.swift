import Foundation
@testable import MarkdownPDF
import Testing

/// The checks of the corpus walk over every file the rest of the tests rendered (issue 69). The files are kept by the
/// build `scripts/check-written-files.sh` makes; without them there is nothing to walk and the suite does not run.
@Suite("Every file the tests render is verified", .enabled(if: ProcessInfo.processInfo.environment["MARKDOWNPDF_CHECK_WRITTEN"] != nil))
struct PDFKeptFileTests {
    @Test("Each kept file is sound, its widths are the font's own and its subsets hold what the pages show")
    func keptFilesAreSound() throws {
        let root = URL(fileURLWithPath: ProcessInfo.processInfo.environment["MARKDOWNPDF_CHECK_WRITTEN"] ?? "")
        let names = try FileManager.default.contentsOfDirectory(atPath: root.path).filter { $0.hasSuffix(".pdf") }.sorted()
        // An empty directory would pass by checking nothing.
        #expect(names.count > 100, "only \(names.count) files were kept")
        var seen: Set<Data> = []
        var findings: [String] = []
        for name in names {
            let data = try Data(contentsOf: root.appendingPathComponent(name))
            guard seen.insert(data).inserted else {
                continue
            }
            var issues = PDFValidation.structureIssues(data)
            issues += try PDFFontWidthCheck.check(data).issues
            issues += try PDFSubsetGlyphCheck.check(data).issues
            findings += issues.map { "\(name): \($0)" }
        }
        print("checked \(seen.count) distinct files of \(names.count)")
        #expect(findings == [], "\(findings.count) findings, first: \(findings.prefix(20))")
    }
}
