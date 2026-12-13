struct PDFTaggedContent {
    struct Element: Equatable {
        var id: Int
        var role: Role
        var parentID: Int?
        var kids: [Kid]
        var attributes: Attributes
    }

    struct Mark: Equatable {
        var pageIndex: Int
        var mcid: Int
        var elementID: Int
    }

    struct Attributes: Equatable {
        var alternateDescription: String?
        var tableHeaderScope: TableHeaderScope?
        var listNumbering: ListNumbering?
        /// The text that stands for the element's content (ISO 32000-1, 14.9.4).
        var actualText: String?

        init(
            alternateDescription: String? = nil,
            tableHeaderScope: TableHeaderScope? = nil,
            listNumbering: ListNumbering? = nil,
            actualText: String? = nil,
        ) {
            self.alternateDescription = alternateDescription
            self.tableHeaderScope = tableHeaderScope
            self.listNumbering = listNumbering
            self.actualText = actualText
        }

        func pdfEntries(documentStrings: MarkdownPDF.Render.Options.DocumentStrings) -> [PDFSyntax.Dictionary.Entry] {
            var entries: [PDFSyntax.Dictionary.Entry] = []
            if let alternateDescription {
                entries.append(.init("Alt", .pdfTextString(alternateDescription, as: documentStrings)))
            }
            if let actualText {
                entries.append(.init("ActualText", .pdfTextString(actualText, as: documentStrings)))
            }
            if let tableHeaderScope {
                entries.append(
                    .init(
                        "A",
                        .pdfDictionary([
                            .init("O", .pdfName("Table")),
                            .init("Scope", .pdfName(tableHeaderScope.rawValue)),
                        ]),
                    ),
                )
            }
            if let listNumbering {
                entries.append(
                    .init(
                        "A",
                        .pdfDictionary([
                            .init("O", .pdfName("List")),
                            .init("ListNumbering", .pdfName(listNumbering.rawValue)),
                        ]),
                    ),
                )
            }
            return entries
        }
    }

    /// A link annotation of a page, named by the page and its place in the page's annotations (ISO 32000-1, 14.7.4.3).
    struct AnnotationRef: Hashable {
        var pageIndex: Int
        var index: Int
    }

    /// The structure element that holds an annotation, under the key the annotation carries as `/StructParent`.
    struct AnnotationOwner: Equatable {
        var key: Int
        var elementID: Int
    }

    enum Kid: Equatable {
        case element(Int)
        case mark(Mark)
        /// An object reference (`/Type /OBJR`) to an annotation of a page.
        case annotation(AnnotationRef)
    }

    enum Role: String, Equatable {
        case document = "Document"
        case paragraph = "P"
        case heading1 = "H1"
        case heading2 = "H2"
        case heading3 = "H3"
        case heading4 = "H4"
        case heading5 = "H5"
        case heading6 = "H6"
        case blockQuote = "BlockQuote"
        case list = "L"
        case listItem = "LI"
        case listLabel = "Lbl"
        case listBody = "LBody"
        case table = "Table"
        case tableRow = "TR"
        case tableHeader = "TH"
        case tableCell = "TD"
        case figure = "Figure"
        case formula = "Formula"
        case code = "Code"
        case tableOfContents = "TOC"
        case tableOfContentsItem = "TOCI"
        case index = "Index"
        case link = "Link"

        static func heading(level: Int) -> Role {
            switch level {
            case 1:
                .heading1
            case 2:
                .heading2
            case 3:
                .heading3
            case 4:
                .heading4
            case 5:
                .heading5
            default:
                .heading6
            }
        }
    }

    enum TableHeaderScope: String, Equatable {
        case column = "Column"
        case row = "Row"
    }

    enum ListNumbering: String, Equatable {
        case ordered = "Decimal"
        case unordered = "Unordered"
    }

    var language: String
    var elements: [Element]
    var marksByPage: [Int: [Mark]]
    /// The first key of the parent tree that is not a page's: the keys of the annotations follow the pages' (ISO 32000-1, 14.7.4.4).
    var annotationKeyBase = 0
    /// The `/StructParent` of each annotation held by an object reference.
    var annotationKeys: [AnnotationRef: Int] = [:]
    /// The same, in key order, with the element that holds the annotation: the entries of the parent tree.
    var annotationOwners: [AnnotationOwner] = []

    var documentElementID: Int {
        0
    }

    func structParents(for pageIndex: Int) -> Int? {
        guard marksByPage[pageIndex]?.isEmpty == false else {
            return nil
        }
        return pageIndex
    }

    var usesCodeRole: Bool {
        elements.contains { $0.role == .code }
    }
}
