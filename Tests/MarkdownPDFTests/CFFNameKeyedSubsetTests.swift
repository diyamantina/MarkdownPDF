import Foundation
@testable import MarkdownPDF
import MathTypeset
import Testing

/// A name-keyed CFF face, such as the bundled math face, goes into a file as the glyphs the pages show. The answer key is the whole face, read by
/// the outline interpreter of MathTypeset, which shares no code with the subsetter: every glyph of the subset has the same steps as in the face.
@Suite("Subset of a name-keyed CFF face")
struct CFFNameKeyedSubsetTests {
    typealias Outline = MathTypeset.OpenType.Outline

    private func bundledFace() throws -> [UInt8] {
        let source = try #require(BundledFonts.latinModernMath)
        let metadata = try TrueTypeFontParser().parse(source.data)
        let record = try #require(metadata.table(named: "CFF "))
        return [UInt8](source.data)[Int(record.offset) ..< Int(record.offset) + Int(record.length)].map(\.self)
    }

    private func subset(_ face: [UInt8], _ glyphs: Set<Int>) throws -> [UInt8] {
        try CFFSubsetter.subset(program: CFFFontProgram(bytes: face), usedGlyphIDs: glyphs, postScriptName: "ABCDEF+Face")
    }

    /// The outline of each glyph a subset holds, by the number it had in the face.
    private func outlines(ofSubset bytes: [UInt8]) throws -> [Int: Outline] {
        let held = try #require(PDFFontWidthCheck.CFF(bytes), "the subset is not a CID-keyed program")
        // The interpreter reads name-keyed programs only. The subset calls no subroutine, so its glyphs alone make such a program.
        let reader = try MathTypeset.OpenType.Outlines(cff: SyntheticCFF(charStrings: held.charStrings).bytes)
        return try held.glyphs.mapValues { glyph in
            try #require(try reader.outline(ofGlyph: UInt16(glyph)))
        }
    }

    @Test("every glyph of the bundled math face is the same in a subset")
    func everyGlyph() throws {
        let face = try bundledFace()
        let whole = try MathTypeset.OpenType.Outlines(cff: face)
        let count = try CFFFontProgram(bytes: face).glyphCount
        let held = try outlines(ofSubset: subset(face, Set(0 ..< count)))
        #expect(held.count == count)
        var steps = 0
        for glyph in 0 ..< count {
            let wanted = try #require(try whole.outline(ofGlyph: UInt16(glyph)))
            steps += wanted.elements.count
            #expect(held[glyph] == wanted, "glyph \(glyph)")
        }
        // Control: the face is read, not a row of empty glyphs.
        #expect(count > 4000 && steps > 100_000, "\(count) glyphs, \(steps) steps")
    }

    @Test("a subset holds the glyphs in use, by their numbers in the face, with their widths and hints")
    func glyphsInUse() throws {
        let face = try bundledFace()
        let bytes = try subset(face, [5, 70, 4000])
        let held = try #require(PDFFontWidthCheck.CFF(bytes))
        #expect(Set(held.glyphs.keys) == [0, 5, 70, 4000])
        #expect(bytes.count < 2000, "\(bytes.count) bytes")
        let source = try #require(BundledFonts.latinModernMath)
        let advances = try TrueTypeFontParser().parse(source.data).hmtx.advanceWidths
        for glyph in [5, 70, 4000] {
            #expect(held.width(ofCID: glyph) == Int(advances[glyph]), "glyph \(glyph)")
        }
        let program = try CFFFontProgram(bytes: bytes)
        #expect(String(decoding: program.fontName, as: UTF8.self) == "ABCDEF+Face")
        let whole = try CFFFontProgram(bytes: face)
        #expect(program.privateDicts.map(\.entries) == whole.privateDicts.map(\.entries))
        #expect(whole.privateDicts.allSatisfy { $0.entries.count > 10 })
    }

    @Test("a number the face does not have is left out")
    func unknownGlyphs() throws {
        let face = try bundledFace()
        #expect(try subset(face, [-1, 5, 70000]) == subset(face, [5]))
        #expect(try PDFFontWidthCheck.CFF(subset(face, [])).map { Set($0.glyphs.keys) } == [0])
    }

    // MARK: - Subroutines

    @Test("local and global subroutines, one inside the other, draw the same")
    func nestedSubroutines() throws {
        // Numbers of subroutines count from -107. Local 0 leaves an operand for its caller, global 0 calls local 1, local 1 draws.
        let glyph: [UInt8] = [139, 139, 21, 32, 10, 32, 29, 14]
        let face = SyntheticCFF(
            charStrings: [[14], glyph],
            globalSubrs: [[33, 10, 11]],
            localSubrs: [[149, 11], [159, 5, 169, 169, 5, 11]],
        ).bytes
        let wanted = try #require(try MathTypeset.OpenType.Outlines(cff: face).outline(ofGlyph: 1))
        #expect(wanted.elements.count > 2)
        #expect(try outlines(ofSubset: subset(face, [1]))[1] == wanted)
    }

    @Test("a mask after hints that a subroutine declares keeps its length")
    func hintMask() throws {
        // Nine stems take two bytes of mask. Four are declared in a subroutine from operands of the glyph.
        let pairs = [UInt8](repeating: 141, count: 8)
        let glyph = pairs + [32, 10] + pairs + [141, 141, 19, 0xFF, 0x80, 139, 139, 21, 159, 159, 5, 14]
        let face = SyntheticCFF(charStrings: [[14], glyph], localSubrs: [[18, 11]]).bytes
        let wanted = try #require(try MathTypeset.OpenType.Outlines(cff: face).outline(ofGlyph: 1))
        #expect(wanted.elements.count > 1)
        #expect(try outlines(ofSubset: subset(face, [1]))[1] == wanted)
    }

    // MARK: - Faces that stay whole

    @Test("a glyph the subsetter cannot rewrite refuses the subset", arguments: [
        // `endchar` with four operands draws two other glyphs, named by their place in the standard encoding.
        ("built from two others", [139, 139, 204, 205, 14]),
        ("built from two others, with a width", [139, 139, 139, 204, 205, 14]),
        // The operand `add` leaves is not known here, so neither are the hints after it.
        ("with arithmetic", [140, 141, 12, 10, 142, 18, 19, 0x80, 14]),
        ("that calls a subroutine the face lacks", [200, 10, 14]),
        ("that calls with nothing to call", [10, 14]),
        ("that ends inside a number", [28, 1]),
        ("that ends inside a mask", [141, 141, 18, 19]),
    ] as [(String, [UInt8])])
    func refused(_ what: String, _ glyph: [UInt8]) throws {
        let face = SyntheticCFF(charStrings: [[14], glyph, [139, 139, 21, 159, 159, 5, 14]], localSubrs: [[11]]).bytes
        #expect(throws: CFFCharstringDesubroutinizer.DesubroutinizeError.self, "a glyph \(what)") { try subset(face, [1]) }
        // The other glyphs of the same face are not in the way of a subset.
        #expect(try PDFFontWidthCheck.CFF(subset(face, [2])).map { Set($0.glyphs.keys) } == [0, 2])
    }

    @Test("subroutines that call each other without end, or twice at every depth, are refused at once", .timeLimit(.minutes(1)))
    func endlessSubroutines() throws {
        let circle = SyntheticCFF(charStrings: [[14], [32, 10, 14]], localSubrs: [[32, 10, 11]]).bytes
        #expect(throws: CFFCharstringDesubroutinizer.DesubroutinizeError.self) { try subset(circle, [1]) }
        // Each calls the next one twice: 2 to the power of 50 calls, and nothing drawn.
        let doubling = (0 ..< 50).map { [UInt8(33 + $0), 10, UInt8(33 + $0), 10, 11] } + [[11]]
        let face = SyntheticCFF(charStrings: [[14], [32, 10, 14]], localSubrs: doubling).bytes
        #expect(throws: CFFCharstringDesubroutinizer.DesubroutinizeError.self) { try subset(face, [1]) }
    }

    @Test("ten calls deep is drawn, eleven is refused, as a reader of the whole face does")
    func depthOfCalls() throws {
        /// Each subroutine calls the next one, the last draws.
        func face(calls: Int) -> [UInt8] {
            let chain = (1 ..< calls).map { [UInt8(32 + $0), 10, 11] } + [[159, 159, 5, 11]]
            return SyntheticCFF(charStrings: [[14], [139, 139, 21, 32, 10, 14]], localSubrs: chain).bytes
        }
        let wanted = try #require(try MathTypeset.OpenType.Outlines(cff: face(calls: 10)).outline(ofGlyph: 1))
        #expect(try outlines(ofSubset: subset(face(calls: 10), [1]))[1] == wanted)
        #expect(throws: (any Error).self) { try MathTypeset.OpenType.Outlines(cff: face(calls: 11)).outline(ofGlyph: 1) }
        #expect(throws: CFFCharstringDesubroutinizer.DesubroutinizeError.self) { try subset(face(calls: 11), [1]) }
    }

    @Test("a glyph that would be longer than the format allows is refused")
    func longGlyph() throws {
        let lines = [UInt8]((0 ..< 10000).flatMap { _ in [140, 140, 5] as [UInt8] })
        let twice: [UInt8] = [139, 139, 21, 32, 10, 32, 10, 14]
        let face = SyntheticCFF(charStrings: [[14], twice, twice.dropLast() + [32, 10, 14]], localSubrs: [lines]).bytes
        #expect(try CFFFontProgram(bytes: subset(face, [1])).charStrings[1].count == 60004)
        #expect(throws: CFFCharstringDesubroutinizer.DesubroutinizeError.self) { try subset(face, [2]) }
    }

    @Test("a subset that would not be smaller than the face is refused, before it is made", .timeLimit(.minutes(1)))
    func notSmaller() throws {
        let face = try bundledFace()
        let program = try CFFFontProgram(bytes: face)
        // Without their subroutines all glyphs together take more than the face.
        #expect(throws: CFFSubsetter.SubsetError.notSmaller) {
            try CFFSubsetter.subset(program: program, usedGlyphIDs: Set(0 ..< program.glyphCount), byteLimit: face.count)
        }
        let half = try CFFSubsetter.subset(program: program, usedGlyphIDs: Set(0 ..< program.glyphCount / 2), byteLimit: face.count)
        #expect(half.count < face.count)
        // Six bytes a glyph, and each would be 60000: without the limit this is a hundred and twenty megabytes.
        let lines = [UInt8]((0 ..< 20000).flatMap { _ in [140, 140, 5] as [UInt8] })
        let heavy = SyntheticCFF(charStrings: [[14]] + Array(repeating: [139, 139, 21, 32, 10, 14], count: 2000), localSubrs: [lines]).bytes
        #expect(throws: CFFSubsetter.SubsetError.notSmaller) {
            try CFFSubsetter.subset(program: CFFFontProgram(bytes: heavy), usedGlyphIDs: Set(1 ... 2000), byteLimit: heavy.count)
        }
    }

    @Test("a face whose glyphs are stroked or written in the older language is refused", arguments: [
        ([141, 12, 5], CFFSubsetter.SubsetError.unsupportedPaintType(2)),
        ([140, 12, 6], CFFSubsetter.SubsetError.unsupportedCharstringType(1)),
    ] as [([UInt8], CFFSubsetter.SubsetError)])
    func otherKindsOfFace(_ entry: [UInt8], _ error: CFFSubsetter.SubsetError) throws {
        var face = SyntheticCFF(charStrings: [[14], [139, 139, 21, 159, 159, 5, 14]])
        #expect(throws: Never.self) { try subset(face.bytes, [1]) }
        face.topEntries = entry
        #expect(throws: error) { try subset(face.bytes, [1]) }
    }

    // MARK: - Private dictionary

    @Test("the private dictionary goes over as written, without the place of its subroutines")
    func privateEntries() throws {
        // BlueValues, then after the subroutines a default width of 500.5 as a real number and a nominal width.
        let (before, after): ([UInt8], [UInt8]) = ([139, 149, 6], [30, 0x50, 0x0A, 0x5F, 20, 239, 21])
        let glyph: [UInt8] = [139, 139, 21, 32, 10, 14]
        var face = SyntheticCFF(charStrings: [[14], glyph], localSubrs: [[159, 159, 5, 11]], privateEntries: (before, after))
        #expect(try CFFFontProgram(bytes: subset(face.bytes, [1])).privateDicts == [.init(entries: before + after, localSubrs: [])])
        // Cut off inside an operator of two bytes: the next byte of the file is not its second.
        face.privateEntries = ([], [12])
        #expect(throws: CFFFontProgram.ParseError.self) { try CFFFontProgram(bytes: face.bytes) }
    }

    // MARK: - Damage

    /// On wasm32 `Int` has 32 bits: a place added to such an offset before it is checked would end the process. Here it is seen that the offset
    /// itself is refused, not the range made from it.
    @Test("an offset near the largest number of 32 bits is refused before anything is added to it")
    func largeOffsets() throws {
        let large: [UInt8] = [0x7F, 0xFF, 0xFF, 0xFF]
        let face = SyntheticCFF(charStrings: [[14], [14]], localSubrs: [[11]]).bytes
        // The last index holds one subroutine: count, size of an offset, two offsets, one byte. The place of the index is the number before it.
        let index = face.count - 12
        var damaged = face
        damaged.replaceSubrange(index + 7 ..< index + 11, with: large)
        #expect(throws: CFFFontProgram.ParseError.self) { try CFFFontProgram(bytes: damaged) }
        damaged = face
        damaged.replaceSubrange(index - 5 ..< index - 1, with: large)
        #expect(throws: CFFFontProgram.ParseError.self) { try CFFFontProgram(bytes: damaged) }
        #expect(throws: Never.self) { try CFFFontProgram(bytes: face) }
    }

    @Test("a damaged face is refused or gives a subset, and never ends the process")
    func damagedFace() {
        let face = SyntheticCFF(
            charStrings: [[14], [139, 139, 21, 32, 10, 32, 29, 14]],
            globalSubrs: [[33, 10, 11]],
            localSubrs: [[149, 11], [159, 5, 169, 169, 5, 11]],
        ).bytes
        var refused = 0
        for end in 0 ..< face.count where (try? subset(Array(face[..<end]), [1])) == nil {
            refused += 1
        }
        for place in face.indices {
            for value in [0, 1, 28, 29, 30, 127, 128, 255] as [UInt8] {
                var bytes = face
                bytes[place] = value
                if (try? subset(bytes, [1])) == nil {
                    refused += 1
                }
            }
        }
        #expect(refused > 100, "\(refused) refused")
    }

    // MARK: - In a file

    private static let formulas = [
        "$$A = x + 1$$",
        "$$\\left(\\begin{matrix}1\\\\2\\end{matrix}\\right) + \\left\\{\\frac{a}{b}\\right\\}$$",
        "$$A = \\begin{bmatrix}1\\\\2\\\\3\\\\4\\\\5\\\\6\\\\7\\\\8\\end{bmatrix} + \\left(\\frac{1}{2}\\right)$$",
        "$$\\int_0^1 \\sqrt{\\frac{x}{2}}\\,dx = \\sum_{n=1}^{\\infty} \\hat{a}_n$$",
        "Text with $E = mc^2$ and $\\sqrt[3]{x}$ in a line.",
    ]

    private func render(_ markdown: String) throws -> Data {
        try MarkdownPDF.Render.Engine(options: .init(mathTypesetting: .enabled)).render(markdown: markdown)
    }

    @Test("a page with formulas holds the glyphs it shows and no more", arguments: formulas)
    func page(_ formula: String) throws {
        let data = try render(formula)
        let check = try PDFSubsetGlyphCheck.check(data)
        #expect(check.shown > 0 && check.issues.isEmpty, "\(check)")
        #expect(try PDFFontWidthCheck.check(data).issues.isEmpty)
        let text = PDFInspector(data).text
        #expect(text.contains("+latinmodern-math") && text.contains("/CIDFontType0C") && !text.contains("/OpenType"))
        #expect(data.count < 60000, "\(data.count) bytes")
    }

    @Test("the face is written once for all pages, with the glyphs of all of them, and the same each time")
    func severalPages() throws {
        // A formula in a heading, one in a line and one set apart, each on a page of its own and each with a letter the others lack.
        let filler = String(repeating: "Words that fill the page.\n\n", count: 60)
        let document = "# The size $q$\n\n\(filler)\n\nThen $z$ in a line.\n\n\(filler)\n\n$$\nk = 1\n$$\n"
        let data = try render(document)
        #expect(try MarkdownPDF.Inspect.Reader(data: data).pages.count > 2)
        #expect(PDFInspector(data).text.components(separatedBy: "/FontFile3").count == 2)
        #expect(try PDFSubsetGlyphCheck.check(data).issues.isEmpty)
        let words = try MarkdownPDF.Inspect.Reader(data: data).pages.flatMap(\.words).map(\.text)
        #expect(["q", "z", "k"].allSatisfy { letter in words.contains { $0.contains(letter) } })
        #expect(try render(document) == data)
    }

    /// The bundled face with the glyph of `x` replaced by one that draws two others.
    private func faceWithUnreadableX() throws -> Data {
        let source = try #require(BundledFonts.latinModernMath)
        let metadata = try TrueTypeFontParser().parse(source.data)
        let glyph = try #require(TrueTypeGlyphMapper(data: source.data, metadata: metadata).map(text: "x", fontSize: 1).glyphs.first?.glyphID)
        let charString = try Data(CFFFontProgram(bytes: bundledFace()).charStrings[Int(glyph)])
        var data = source.data
        let place = try #require(data.range(of: charString))
        try #require(data.range(of: charString, in: place.upperBound ..< data.endIndex) == nil)
        let built: [UInt8] = [139, 139, 204, 205, 14]
        data.replaceSubrange(place.lowerBound ..< place.lowerBound + built.count, with: built)
        return data
    }

    @Test("a face with a glyph that cannot be rewritten goes out whole, under its own name", arguments: [false, true])
    func wholeFace(inCollection: Bool) throws {
        let face = try faceWithUnreadableX()
        let data = inCollection ? SyntheticTrueTypeFont.makeCollection(faces: [face, face]) : face
        let source = MarkdownPDF.Render.Options.EmbeddedFontSource(data: data, baseName: "Damaged", faceIndex: inCollection ? 1 : 0)
        let engine = MarkdownPDF.Render.Engine(options: .init(embeddedFonts: .allRoles(source)))
        let whole = try engine.render(markdown: "x")
        let text = PDFInspector(whole).text
        // `Type1C` under a composite font would be refused by PDF/A and PDF/UA.
        #expect(text.contains("/OpenType") && !text.contains("+Damaged") && !text.contains("/CIDFontType0C") && !text.contains("/Type1C"))
        #expect(whole.count > 500_000)
        // The fault is in one glyph: a page without it gets its subset.
        let other = try PDFInspector(engine.render(markdown: "y")).text
        #expect(other.contains("+Damaged") && other.contains("/CIDFontType0C") && !other.contains("/OpenType"))
    }
}
