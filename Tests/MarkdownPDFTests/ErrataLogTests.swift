import Foundation
import Testing

/// Issue 87: every defect found after the 1.0 candidate and since closed has a row in `Docs/errata.md`, with its cause
/// and a test file that exists. A defect is an issue file labelled `bug` whose creation day is the candidate's day or
/// later.
@Suite("The errata log")
struct ErrataLogTests {
    struct Issue {
        var name: String
        var created: String
        var isClosedBug: Bool
    }

    static var root: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    /// The front matter facts of an issue file.
    static func issue(
        named name: String,
        text: String,
    ) -> Issue {
        let head = text.components(separatedBy: "\n---").first ?? ""
        let lines = head.split(separator: "\n").map(String.init)
        func value(_ key: String) -> String {
            lines.first { $0.hasPrefix(key + ":") }
                .map { $0.dropFirst(key.count + 1).trimmingCharacters(in: .whitespaces) } ?? ""
        }
        let labels = value("labels").split { !$0.isLetter && $0 != "-" }.map(String.init)
        return Issue(
            name: name,
            created: String(value("created").prefix(10)),
            isClosedBug: labels.contains("bug") && value("state") == "closed",
        )
    }

    /// What is wrong with a log, given the issues and the names of the test files. Empty when it is whole.
    static func problems(
        log: String,
        issues: [Issue],
        tests: Set<String>,
    ) -> [String] {
        let lines = log.split(separator: "\n").map(String.init)
        guard let candidate = lines.first(where: { $0.hasPrefix("Candidate: ") })?.dropFirst("Candidate: ".count) else {
            return ["no Candidate line"]
        }
        let rows = lines.filter { $0.hasPrefix("| ") && !$0.hasPrefix("| Issue ") }.map { line in
            line.split(separator: "|", omittingEmptySubsequences: false)
                .dropFirst()
                .dropLast()
                .map { $0.trimmingCharacters(in: .whitespaces) }
        }
        var found: [String] = []
        for row in rows {
            guard row.count == 4, !row.contains("") else {
                found.append("a row without four filled cells: \(row)")
                continue
            }
            if !tests.contains(row[3]) {
                found.append("no such test: \(row[3])")
            }
        }
        if candidate == "none yet" {
            return found
        }
        for issue in issues where issue.isClosedBug && issue.created >= candidate {
            let number = String(issue.name.prefix { $0.isNumber })
            let isDated = issue.name.hasPrefix("20") && number.count == 4
            let keys = isDated || number.isEmpty ? [issue.name] : [issue.name, number]
            if !rows.contains(where: { keys.contains($0.first ?? "") }) {
                found.append("no row: \(issue.name)")
            }
        }
        return found
    }

    @Test("the log is whole for the issues of this repository")
    func logIsWhole() throws {
        let folder = Self.root.appendingPathComponent("issues")
        let issues = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".md") }
            .map { file in
                let text = try String(contentsOf: folder.appendingPathComponent(file), encoding: .utf8)
                return Self.issue(named: String(file.dropLast(3)), text: text)
            }
        let closed = issues.filter(\.isClosedBug).count
        #expect(closed >= 1, "no closed bug read: the reading of the issues is broken")
        let testFolder = Self.root.appendingPathComponent("Tests")
        let tests = try Set(
            FileManager.default.subpathsOfDirectory(atPath: testFolder.path)
                .filter { $0.hasSuffix(".swift") }
                .map { String($0.split(separator: "/").last?.dropLast(6) ?? "") },
        )
        let log = try String(contentsOf: Self.root.appendingPathComponent("Docs/errata.md"), encoding: .utf8)
        #expect(Self.problems(log: log, issues: issues, tests: tests) == [])
    }

    @Test("planted faults: a missing row, an empty cause and a test that does not exist are each reported")
    func plantedFaults() {
        let bug = "---\nstate: closed\nlabels: [bug, layout]\ncreated: 2027-01-02\n---\n"
        let issues = [Self.issue(named: "90-a-defect", text: bug), Self.issue(named: "2027-01-03-another", text: bug)]
        let head = "Candidate: 2027-01-01\n\n| Issue | Closed | Cause | Test |\n|---|---|---|---|\n"
        let first = "| 90 | 2027-01-04 | a cause | SomeTests |"
        let whole = head + first + "\n| 2027-01-03-another | 2027-01-04 | c | SomeTests |"
        #expect(Self.problems(log: whole, issues: issues, tests: ["SomeTests"]) == [])
        let missing = ["no row: 90-a-defect", "no row: 2027-01-03-another"]
        #expect(Self.problems(log: head, issues: issues, tests: []) == missing)
        let empty = whole.replacingOccurrences(of: "a cause", with: " ")
        #expect(Self.problems(log: empty, issues: issues, tests: ["SomeTests"]).count == 1)
        #expect(Self.problems(log: whole, issues: issues, tests: []).count == 2)
        let none = head.replacingOccurrences(of: "2027-01-01", with: "none yet")
        #expect(Self.problems(log: none, issues: issues, tests: []) == [])
    }
}
