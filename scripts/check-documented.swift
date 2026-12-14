#!/usr/bin/env swift
// Lists the public symbols that have no documentation comment, from the compiler's own list of them.
//
// Make the list first, then run this from the repository root:
//
//     swift package --scratch-path .build dump-symbol-graph --minimum-access-level public
//     swift scripts/check-documented.swift .build
//
// Exit 0: every public symbol written in Sources has a comment. Exit 1: they are listed. Exit 2: there is no list.

import Foundation

struct Graph: Decodable {
    struct Symbol: Decodable {
        struct Location: Decodable {
            struct Position: Decodable {
                var line: Int
            }

            var uri: String
            var position: Position
        }

        struct Identifier: Decodable {
            var precise: String
        }

        struct Documentation: Decodable {}

        struct Kind: Decodable {
            var identifier: String
        }

        var kind: Kind
        var identifier: Identifier
        var pathComponents: [String]
        var docComment: Documentation?
        var location: Location?
    }

    var symbols: [Symbol]
}

let modules = ["MarkdownPDF", "MarkdownPDFLinux", "MarkdownPDFMac", "MarkdownPDFNamespace", "MarkdownPDFResume"]
let root = FileManager.default.currentDirectoryPath + "/"
let build = CommandLine.arguments.dropFirst().first ?? ".build"

var graphs: [URL] = []
while let item = (FileManager.default.enumerator(atPath: build)?.allObjects as? [String]) {
    graphs = item.filter { path in
        let name = (path as NSString).lastPathComponent
        return name.hasSuffix(".symbols.json") && modules.contains { name == "\($0).symbols.json" || name.hasPrefix("\($0)@") }
    }.map { URL(fileURLWithPath: build).appendingPathComponent($0) }
    break
}

guard !graphs.isEmpty else {
    FileHandle.standardError.write(Data("check-documented: no symbol list under \(build), see the head of this file\n".utf8))
    exit(2)
}

var seen = Set<String>()
var missing = Set<String>()
for url in graphs {
    let graph = try JSONDecoder().decode(Graph.self, from: Data(contentsOf: url))
    for symbol in graph.symbols {
        // A symbol the compiler makes up has no place in the sources. An `extension` of another module's type is not a
        // symbol of its own: the type is counted where it is declared.
        guard symbol.kind.identifier != "swift.extension",
              let location = symbol.location,
              let path = URL(string: location.uri)?.path,
              path.hasPrefix(root + "Sources/"),
              !symbol.identifier.precise.contains("::SYNTHESIZED::")
        else {
            continue
        }
        seen.insert(symbol.identifier.precise)
        if symbol.docComment == nil {
            missing.insert("\(path.dropFirst(root.count)):\(location.position.line + 1) \(symbol.pathComponents.joined(separator: "."))")
        }
    }
}

for line in missing.sorted() {
    print(line)
}

print("check-documented: \(missing.count) of \(seen.count) public symbols have no documentation comment")
exit(missing.isEmpty ? 0 : 1)
