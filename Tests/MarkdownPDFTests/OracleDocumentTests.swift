import Foundation
import Testing

/// Issue 66: `Docs/oracle.md` states the answer key of every correctness surface. A surface without a section, a
/// section without a field or with an empty one, and a suite that does not exist are each a problem.
@Suite("The oracle document")
struct OracleDocumentTests {
    static let surfaces = [
        "PDF writer",
        "PDF reader",
        "TrueType and CFF fonts",
        "Text shaping",
        "Colour emoji and symbols",
        "Markdown parser and block layout",
        "Drawn content",
        "Tagged PDF",
        "Index and table of contents",
        "Math adapter",
        "Images",
        "Deflate coder",
        "Cover",
        "Colophon",
        "Page numbers and page labels",
        "Undrawn-character report",
        "Merge render",
        "Resume template",
    ]

    static let fields = [
        "Question",
        "Domain",
        "Authority",
        "Equivalence",
        "Failure report",
        "Cases",
        "Negative controls",
        "Parity",
        "Open",
    ]

    /// The fields of each numbered section, `## 3. Name`, with the text of a field joined over its lines.
    static func sections(of document: String) -> [(title: String, fields: [String: String])] {
        var found: [(title: String, fields: [String: String])] = []
        var inSection = false
        var field: String?
        for line in document.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) {
            if line.hasPrefix("## ") {
                let rest = line.dropFirst(3)
                let number = rest.prefix { $0.isNumber }
                inSection = !number.isEmpty && rest.dropFirst(number.count).hasPrefix(". ")
                field = nil
                if inSection {
                    found.append((String(rest.dropFirst(number.count + 2)), [:]))
                }
            } else if inSection, line.hasPrefix("- **"), let end = line.range(of: "**:") {
                let name = String(line[line.index(line.startIndex, offsetBy: 4) ..< end.lowerBound])
                field = name
                found[found.count - 1].fields[name] = line[end.upperBound...].trimmingCharacters(in: .whitespaces)
            } else if inSection, let name = field, line.hasPrefix("  ") {
                let more = line.trimmingCharacters(in: .whitespaces)
                let soFar = found[found.count - 1].fields[name] ?? ""
                found[found.count - 1].fields[name] = soFar.isEmpty ? more : soFar + " " + more
            } else {
                field = nil
            }
        }
        return found
    }

    /// The names in backquotes that end in `Tests`.
    static func suitesNamed(in document: String) -> Set<String> {
        let quoted = document.split(separator: "`", omittingEmptySubsequences: false)
            .enumerated()
            .filter { $0.offset % 2 == 1 }
            .map { String($0.element) }
        return Set(quoted.filter { $0.hasSuffix("Tests") && $0.allSatisfy(\.isLetter) })
    }

    /// What is wrong with a document, given the names of the test files. Empty when it is whole.
    static func problems(
        document: String,
        tests: Set<String>,
    ) -> [String] {
        let sections = sections(of: document)
        var found: [String] = []
        for surface in surfaces {
            guard let section = sections.first(where: { $0.title.hasPrefix(surface) }) else {
                found.append("no section: \(surface)")
                continue
            }
            for field in fields where (section.fields[field] ?? "").isEmpty {
                found.append("\(surface): no \(field)")
            }
        }
        for suite in suitesNamed(in: document).subtracting(tests).sorted() {
            found.append("no such suite: \(suite)")
        }
        return found
    }

    static var root: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    @Test("every surface has its section, every field has text, every suite named exists")
    func documentIsWhole() throws {
        let document = try String(contentsOf: Self.root.appendingPathComponent("Docs/oracle.md"), encoding: .utf8)
        let testFolder = Self.root.appendingPathComponent("Tests")
        let tests = try Set(
            FileManager.default.subpathsOfDirectory(atPath: testFolder.path)
                .filter { $0.hasSuffix(".swift") }
                .map { String($0.split(separator: "/").last?.dropLast(6) ?? "") },
        )
        #expect(Self.suitesNamed(in: document).count > 50, "the suite names are not being read")
        #expect(Self.problems(document: document, tests: tests) == [])
    }

    @Test("planted faults: a missing section, a missing field, an empty field and an unknown suite are each reported")
    func plantedFaults() {
        let whole = Self.surfaces.enumerated().map { number, surface in
            let lines = Self.fields.map { "- **\($0)**: text, `SomeTests`." }
            return "## \(number + 1). \(surface)\n\n" + lines.joined(separator: "\n")
        }.joined(separator: "\n\n")
        #expect(Self.problems(document: whole, tests: ["SomeTests"]) == [])
        #expect(Self.problems(document: whole, tests: []) == ["no such suite: SomeTests"])

        let noSection = whole.replacingOccurrences(of: "## 2. PDF reader", with: "## Notes")
        #expect(Self.problems(document: noSection, tests: ["SomeTests"]) == ["no section: PDF reader"])

        let first = "## 1. PDF writer\n\n- **Question**: text, `SomeTests`."
        let noField = whole.replacingOccurrences(of: first, with: "## 1. PDF writer\n")
        #expect(Self.problems(document: noField, tests: ["SomeTests"]) == ["PDF writer: no Question"])

        let emptyField = whole.replacingOccurrences(of: first, with: "## 1. PDF writer\n\n- **Question**:")
        #expect(Self.problems(document: emptyField, tests: ["SomeTests"]) == ["PDF writer: no Question"])

        let wrapped = whole.replacingOccurrences(of: first, with: "## 1. PDF writer\n\n- **Question**:\n  text.")
        #expect(Self.problems(document: wrapped, tests: ["SomeTests"]) == [])
    }
}
