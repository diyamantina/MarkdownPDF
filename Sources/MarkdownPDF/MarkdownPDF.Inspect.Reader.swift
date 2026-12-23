import Foundation
@_exported import MarkdownPDFNamespace

public extension MarkdownPDF.Inspect {
    /// Reads a PDF back: its pages and their sizes, the text on each page, the document
    /// title and author, the outline, and the links.
    ///
    /// The reader exists so that what ``MarkdownPDF/Render/Engine`` wrote can be checked from
    /// Swift, on every platform the engine builds on, without another program. It reads
    /// the files this engine writes: a classic cross-reference table, streams stored
    /// plainly or with `FlateDecode`, text shown with `Tj` in the base fonts
    /// (`WinAnsiEncoding`) or in embedded fonts with a `/ToUnicode` map, and
    /// `/ActualText` spans. It is not a general PDF reader. A file that uses a feature
    /// outside that set (a cross-reference stream, an encrypted file, another stream
    /// filter) throws ``ReadError/unsupported(_:)`` and is never read wrongly.
    ///
    /// ```swift
    /// let pdf = try MarkdownPDF.Render.Engine().render(markdown: "# Title\n\nBody text.")
    /// let document = try MarkdownPDF.Inspect.Reader(data: pdf)
    /// document.pageCount          // 1
    /// document.pages[0].lines     // ["Title", "Body text."]
    /// document.outline.map(\.title) // ["Title"]
    /// ```
    struct Reader: Sendable {
        /// The pages, in order.
        public let pages: [Page]
        /// The fonts the pages use, each once, sorted by name.
        public let fonts: [Font]
        /// Whether the catalog marks the document as tagged and holds a structure tree.
        public let isTagged: Bool
        /// The Info dictionary `/Title`, or nil when there is none.
        public let title: String?
        /// The Info dictionary `/Author`, or nil when there is none.
        public let author: String?
        /// The Info dictionary `/Subject`, or nil when there is none.
        public let subject: String?
        /// The Info dictionary `/Keywords`, or nil when there is none.
        public let keywords: String?
        /// The Info dictionary custom key `/Source` (``MarkdownPDF/Render/Options/sourceURL``), or nil when there is none.
        public let sourceURL: String?
        /// The entries of the outline, empty when there is none.
        public let outline: [OutlineItem]
        /// The version the header names, such as `1.4` for `%PDF-1.4`.
        public let version: String
        /// The Info dictionary `/Producer`, or nil when there is none.
        public let producer: String?
        /// The natural language of the document (the catalog `/Lang`), such as `en-US`.
        public let language: String?
        /// Whether the catalog asks a viewer to show the document title in its window
        /// (`/ViewerPreferences /DisplayDocTitle true`), as PDF/UA requires.
        public let displaysDocumentTitle: Bool
        /// The XMP packet of the catalog `/Metadata` stream as text, or nil when there is none.
        public let xmpMetadata: String?
        /// The output intents of the catalog, in order.
        public let outputIntents: [OutputIntent]
        /// The elements directly under the root of the structure tree, each with its
        /// own children. Empty when the document has no structure tree.
        public let structure: [StructureElement]

        /// How many pages there are.
        public var pageCount: Int {
            pages.count
        }

        /// The PDF/A part and level the XMP metadata declares, such as `2A`, or nil
        /// when it declares none. A declaration is a claim, not a proof of conformance.
        public var pdfAConformance: String? {
            guard let part = xmpProperty("pdfaid:part") else {
                return nil
            }
            return part + (xmpProperty("pdfaid:conformance") ?? "")
        }

        /// The PDF/UA part the XMP metadata declares, such as 1, or nil when it
        /// declares none. A declaration is a claim, not a proof of conformance.
        public var pdfUAPart: Int? {
            xmpProperty("pdfuaid:part").flatMap { Int($0) }
        }

        /// The value of a simple XMP property, written as an element or as an attribute.
        func xmpProperty(_ name: String) -> String? {
            guard let xmp = xmpMetadata else {
                return nil
            }
            if let open = xmp.range(of: "<\(name)>"), let close = xmp.range(of: "</\(name)>", range: open.upperBound ..< xmp.endIndex) {
                return xmp[open.upperBound ..< close.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if let open = xmp.range(of: "\(name)=\""), let close = xmp.range(of: "\"", range: open.upperBound ..< xmp.endIndex) {
                return String(xmp[open.upperBound ..< close.lowerBound])
            }
            return nil
        }

        /// Checks the structure of a file this engine wrote and returns what is wrong
        /// with it, or nothing when it is sound.
        ///
        /// Every object the cross-reference table lists is read where the table says it
        /// is: it carries its own number, it parses, it ends with `endobj`, and a stream
        /// ends exactly where its `/Length` says. Every reference names an object the
        /// file holds, and every object is reached from the trailer. Every stream the reader can decode decodes. The page tree is
        /// walked: each node counts the pages under it and each child names its parent.
        /// The trailer `/Size` covers every object, the file ends with `%%EOF`, and the
        /// whole document reads with ``init(data:)``.
        public static func structureIssues(in data: Data) -> [StructureIssue] {
            PDFReadStructure.issues(in: Array(data))
        }

        /// The text of every page, pages separated by a form feed.
        public var text: String {
            pages.map(\.text).joined(separator: "\u{0C}")
        }

        /// Every link of the document, page after page.
        public var links: [Link] {
            pages.flatMap(\.links)
        }

        /// Reads `data`. Throws a ``ReadError`` when the file is not a PDF this reader reads.
        public init(data: Data) throws {
            try self.init(data: data, limits: PDFReadObjects.Limits(inputBytes: data.count))
        }

        /// Reads `data` within `limits`.
        init(data: Data, limits: PDFReadObjects.Limits) throws {
            let store = try PDFReadObjects(bytes: Array(data), limits: limits)
            let catalog = try store.dictionary(store.trailer["Root"], what: "the catalog")
            var visited = Set<Int>()
            var leaves: [Leaf] = []
            try Self.collectPages(catalog["Pages"], depth: 1, inherited: [:], store: store, visited: &visited, into: &leaves)
            let pageObjects = leaves.map(\.object)
            var fonts = Set<Font>()
            var known: [Int: PDFReadContent.Font] = [:]
            pages = try leaves.map { try Self.page($0, store: store, fonts: &fonts, known: &known) }
            self.fonts = fonts.sorted { ($0.name, $0.isEmbedded ? 1 : 0) < ($1.name, $1.isEmbedded ? 1 : 0) }
            let marked = try store.resolve(store.resolve(catalog["MarkInfo"]).dictionary?["Marked"]) == .boolean(true)
            isTagged = try marked && store.resolve(catalog["StructTreeRoot"]).dictionary != nil

            let info = try store.resolve(store.trailer["Info"]).dictionary ?? [:]
            title = try store.resolve(info["Title"]).bytes.map(Self.textString)
            author = try store.resolve(info["Author"]).bytes.map(Self.textString)
            subject = try store.resolve(info["Subject"]).bytes.map(Self.textString)
            keywords = try store.resolve(info["Keywords"]).bytes.map(Self.textString)
            sourceURL = try store.resolve(info["Source"]).bytes.map(Self.textString)

            var outline: [OutlineItem] = []
            if let root = try store.resolve(catalog["Outlines"]).dictionary {
                var seen = Set<Int>()
                // Looked up, not searched, so that an outline as long as the page tree does not cost their product.
                let indexOfPage = Dictionary(pageObjects.enumerated().map { ($0.element, $0.offset) }) { first, _ in first }
                try Self.collectOutline(first: root["First"], level: 1, store: store, indexOfPage: indexOfPage, visited: &seen, into: &outline)
            }
            self.outline = outline

            version = PDFReadStructure.version(of: store.bytes)
            producer = try store.resolve(info["Producer"]).bytes.map(Self.textString)
            language = try store.resolve(catalog["Lang"]).bytes.map(Self.textString)
            let preferences = try store.resolve(catalog["ViewerPreferences"]).dictionary ?? [:]
            displaysDocumentTitle = try store.resolve(preferences["DisplayDocTitle"]) == .boolean(true)
            if case .stream = try store.resolve(catalog["Metadata"]) {
                xmpMetadata = try String(decoding: store.streamData(catalog["Metadata"]), as: UTF8.self)
            } else {
                xmpMetadata = nil
            }
            outputIntents = try PDFReadStructure.outputIntents(of: catalog, store: store)
            structure = try PDFReadStructure.elements(of: catalog, store: store)
        }

        // MARK: Strings

        /// A text string (ISO 32000-1, 7.9.2.2): UTF-16BE after a byte order mark, else
        /// one byte for each character, read as WinAnsi, which is how this engine writes it.
        static func textString(_ bytes: [UInt8]) -> String {
            if bytes.count >= 2, bytes[0] == 0xFE, bytes[1] == 0xFF {
                return utf16BigEndian(Array(bytes.dropFirst(2)))
            }
            var scalars = String.UnicodeScalarView()
            scalars.append(contentsOf: bytes.map(PDFTextEncoding.winAnsiScalar))
            return String(scalars)
        }

        static func utf16BigEndian(_ bytes: [UInt8]) -> String {
            let units = stride(from: 0, to: bytes.count - 1, by: 2).map { UInt16(bytes[$0]) << 8 | UInt16(bytes[$0 + 1]) }
            return String(decoding: units, as: UTF16.self)
        }

        // MARK: Pages

        /// A page as the walk through the page tree finds it.
        private struct Leaf {
            var object: Int
            var dictionary: [String: PDFReadValue]
            /// What the page takes from the nodes above it, or has itself.
            var inherited: [String: PDFReadValue]
        }

        /// Walks the page tree. Nothing of a page is read here: the walk calls itself for each level, and the stack of a small thread has no room for more at its end.
        private static func collectPages(
            _ node: PDFReadValue?,
            depth: Int,
            inherited: [String: PDFReadValue],
            store: PDFReadObjects,
            visited: inout Set<Int>,
            into leaves: inout [Leaf],
        ) throws {
            try PDFReadStructure.checkDepth(depth, of: "page tree")
            var objectNumber = 0
            if case let .reference(number)? = node {
                guard visited.insert(number).inserted else {
                    throw ReadError.malformed("the page tree loops")
                }
                objectNumber = number
            }
            let dictionary = try store.dictionary(node, what: "a page tree node")
            var inherited = inherited
            for key in ["MediaBox", "Resources"] {
                if let value = dictionary[key] {
                    inherited[key] = value
                }
            }
            if dictionary["Type"]?.name == "Pages" {
                for kid in try store.resolve(dictionary["Kids"]).array ?? [] {
                    try collectPages(kid, depth: depth + 1, inherited: inherited, store: store, visited: &visited, into: &leaves)
                }
                return
            }
            leaves.append(Leaf(object: objectNumber, dictionary: dictionary, inherited: inherited))
        }

        private static func page(_ leaf: Leaf, store: PDFReadObjects, fonts used: inout Set<Font>, known: inout [Int: PDFReadContent.Font]) throws -> Page {
            let box = try (store.resolve(leaf.inherited["MediaBox"]).array ?? []).map { try store.resolve($0).number ?? 0 }
            guard box.count == 4 else {
                throw ReadError.malformed("a page has no media box")
            }
            let resources = try store.resolve(leaf.inherited["Resources"]).dictionary ?? [:]
            let fonts = try PDFReadContent.fonts(in: store.resolve(resources["Font"]).dictionary ?? [:], store: store, known: &known)
            for font in fonts.values {
                used.insert(Font(name: font.name, isEmbedded: font.isEmbedded))
            }
            var content: [UInt8] = []
            let contents = try store.resolve(leaf.dictionary["Contents"])
            for part in contents.array ?? [contents] {
                guard case .stream = try store.resolve(part) else {
                    continue
                }
                content += try store.streamData(part)
                content.append(0x0A)
            }
            let text = try PDFReadContent.text(in: content, fonts: fonts)
            return try Page(
                size: MarkdownPDF.Render.Options.PageSize(width: box[2] - box[0], height: box[3] - box[1]),
                runs: text.runs,
                links: links(of: leaf.dictionary, store: store),
                words: text.words,
            )
        }

        private static func links(of page: [String: PDFReadValue], store: PDFReadObjects) throws -> [Link] {
            var links: [Link] = []
            for annotation in try store.resolve(page["Annots"]).array ?? [] {
                guard let dictionary = try store.resolve(annotation).dictionary, dictionary["Subtype"]?.name == "Link" else {
                    continue
                }
                let rect = try (store.resolve(dictionary["Rect"]).array ?? []).map { try store.resolve($0).number ?? 0 }
                guard rect.count == 4, let target = try linkTarget(of: dictionary, store: store) else {
                    continue
                }
                try links.append(Link(
                    x: min(rect[0], rect[2]),
                    y: min(rect[1], rect[3]),
                    width: abs(rect[2] - rect[0]),
                    height: abs(rect[3] - rect[1]),
                    target: target,
                    structParent: store.resolve(dictionary["StructParent"]).integer("a link /StructParent"),
                    quadPoints: quadPoints(of: dictionary, store: store),
                ))
            }
            return links
        }

        /// The numbers of an annotation's `/QuadPoints`, or empty when it has none.
        static func quadPoints(of annotation: [String: PDFReadValue], store: PDFReadObjects) throws -> [Double] {
            try (store.resolve(annotation["QuadPoints"]).array ?? []).map { try store.resolve($0).number ?? 0 }
        }

        /// Where a link annotation leads: its URI action, or its destination.
        static func linkTarget(of annotation: [String: PDFReadValue], store: PDFReadObjects) throws -> LinkTarget? {
            let action = try store.resolve(annotation["A"]).dictionary ?? [:]
            if let uri = try store.resolve(action["URI"]).bytes {
                return .uri(textString(uri))
            }
            if let name = try destinationName(annotation["Dest"] ?? action["D"], store: store) {
                return .destination(name)
            }
            return nil
        }

        private static func destinationName(_ value: PDFReadValue?, store: PDFReadObjects) throws -> String? {
            switch try store.resolve(value) {
            case let .string(bytes): textString(bytes)
            case let .name(name): name
            default: nil
            }
        }

        // MARK: Outline

        private static func collectOutline(
            first: PDFReadValue?,
            level: Int,
            store: PDFReadObjects,
            indexOfPage: [Int: Int],
            visited: inout Set<Int>,
            into outline: inout [OutlineItem],
        ) throws {
            var next = first
            while case let .reference(number)? = next {
                guard visited.insert(number).inserted else {
                    throw ReadError.malformed("the outline loops")
                }
                try PDFReadStructure.checkDepth(level, of: "outline")
                let item = try store.dictionary(next, what: "an outline entry")
                let action = try store.resolve(item["A"]).dictionary ?? [:]
                let destination = item["Dest"] ?? action["D"]
                // An explicit destination is an array that starts with its page.
                var pageIndex: Int?
                if case let .reference(page)? = try store.resolve(destination).array?.first {
                    pageIndex = indexOfPage[page]
                }
                try outline.append(OutlineItem(
                    title: store.resolve(item["Title"]).bytes.map(textString) ?? "",
                    level: level,
                    destination: destinationName(destination, store: store),
                    pageIndex: pageIndex,
                ))
                try collectOutline(first: item["First"], level: level + 1, store: store, indexOfPage: indexOfPage, visited: &visited, into: &outline)
                next = item["Next"]
            }
        }
    }
}
