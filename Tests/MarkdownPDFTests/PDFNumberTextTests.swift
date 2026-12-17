import Foundation
@testable import MarkdownPDF
import Testing

/// Numbers and bytes are written with whole numbers. The answer key is the format string they were written with before, which is slow and plain.
@Suite("The text of numbers and bytes")
struct PDFNumberTextTests {
    private static func key(_ value: Double) -> String {
        guard value.isFinite else {
            return "0"
        }
        return String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), (value * 1000).rounded() / 1000).replacingOccurrences(of: ".000", with: "")
    }

    private func check(_ value: Double) {
        let written = PDFSyntax.Number(value).serialized
        let key = Self.key(value)
        if written != key {
            Issue.record("\(value): \(written), not \(key)")
        }
    }

    @Test("the edges", arguments: [
        0, -0.0, 0.0004, -0.0004, 0.0005, -0.0005, 0.9995, -0.9995, 0.1, 1, -1, 1000, 0.001, 0.01, 999.9994, 999.9996, 1e9, -1e9, 999_999_999.999, 1_000_000_000.001, 1e15,
        1e300, -1e300, .greatestFiniteMagnitude, .leastNonzeroMagnitude, .infinity, -.infinity, .nan,
    ])
    func edges(_ value: Double) {
        check(value)
    }

    @Test("every thousandth up to 100, and the numbers around its half")
    func thousandths() {
        for index in 0 ... 100_000 {
            let value = Double(index) / 1000
            for near in [value, -value, value + 0.0005, (value + 0.0005).nextDown, (value + 0.0005).nextUp] {
                check(near)
            }
        }
    }

    @Test("numbers of all sizes")
    func sizes() {
        var seed: UInt64 = 1
        for _ in 0 ..< 100_000 {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            check(Double(Int64(bitPattern: seed) >> 20) / pow(10, Double(seed % 14)))
        }
    }

    @Test("every byte")
    func bytes() {
        let key = (0 ... 255).map { String(format: "%02X", $0) }.joined()
        #expect(PDFSyntax.HexString(bytes: Array(0 ... 255)).serialized == "<\(key)>")
    }
}
